-- ============================================
-- INSERT, UPDATE, DELETE - Integration Test
-- Run ONLY in internship_setup_test
-- ============================================
-- Part 1: insert, update, delete (runs inside BEGIN ... ROLLBACK).
-- Part 2: empty-source guard. The guard failure is committed to audit_log
--         by the procedure, so this part cannot run inside a transaction.
--         It uses its own two tables and deletes only what it created.
-- Run with Option+X (script mode). When DBeaver shows the error on the CALL
-- in Part 2, click Skip (not "Skip all"); the script then continues.

-- Database guard
DO $$
BEGIN
    IF current_database() <> 'internship_setup_test' THEN
        RAISE EXCEPTION 'Wrong database: %. Run this test only in internship_setup_test.', current_database();
    END IF;
END;
$$;

-- ============================================
-- PART 1: insert, update, delete
-- ============================================
BEGIN;

DELETE FROM landing_sales WHERE sale_id IN (9001, 9002);
DELETE FROM staging_sales WHERE sale_id IN (9001, 9002);

-- Two test rows, so the source never becomes empty
INSERT INTO landing_sales
    (sale_id, product_name, quantity, price, sale_date)
VALUES
    (9001, 'Test Keyboard', 1, 75.00, '2026-11-09'),
    (9002, 'Test Mouse',    2, 20.00, '2026-11-09');

-- 1. INSERT
CALL insert_update_delete_sales();

DO $$
DECLARE
    v_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_count
    FROM staging_sales
    WHERE (sale_id = 9001 AND product_name = 'Test Keyboard' AND price = 75.00)
       OR (sale_id = 9002 AND product_name = 'Test Mouse'    AND price = 20.00);

    IF v_count <> 2 THEN
        RAISE EXCEPTION 'FAIL: INSERT test, expected 2 rows, found %', v_count;
    END IF;
    RAISE NOTICE 'PASS: INSERT test';
END;
$$;

-- 2. UPDATE
UPDATE landing_sales SET price = 65.00 WHERE sale_id = 9001;

CALL insert_update_delete_sales();

DO $$
DECLARE
    v_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_count
    FROM staging_sales
    WHERE sale_id = 9001 AND price = 65.00;

    IF v_count <> 1 THEN
        RAISE EXCEPTION 'FAIL: UPDATE test, expected 1 updated row, found %', v_count;
    END IF;
    RAISE NOTICE 'PASS: UPDATE test';
END;
$$;

-- 3. DELETE
DELETE FROM landing_sales WHERE sale_id = 9001;

CALL insert_update_delete_sales();

DO $$
DECLARE
    v_deleted INTEGER;
    v_kept    INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_deleted FROM staging_sales WHERE sale_id = 9001;
    SELECT COUNT(*) INTO v_kept    FROM staging_sales WHERE sale_id = 9002;

    IF v_deleted <> 0 OR v_kept <> 1 THEN
        RAISE EXCEPTION 'FAIL: DELETE test, found % row(s) of 9001 and % of 9002', v_deleted, v_kept;
    END IF;
    RAISE NOTICE 'PASS: DELETE test';
END;
$$;

-- 4. Final consistency check: staging must match landing
DO $$
DECLARE
    v_mismatch INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_mismatch
    FROM landing_sales AS l
    FULL OUTER JOIN staging_sales AS s
        ON l.sale_id = s.sale_id
    WHERE l.sale_id IS NULL
       OR s.sale_id IS NULL
       OR ROW(l.product_name, l.quantity, l.price, l.sale_date)
          IS DISTINCT FROM
          ROW(s.product_name, s.quantity, s.price, s.sale_date);

    IF v_mismatch <> 0 THEN
        RAISE EXCEPTION 'FAIL: consistency check, % mismatched row(s)', v_mismatch;
    END IF;
    RAISE NOTICE 'PASS: consistency check';
END;
$$;

-- Undo all test changes of Part 1
ROLLBACK;

-- ============================================
-- PART 2: empty-source guard
-- ============================================
-- Clean up leftovers of an earlier run (only what this test creates)
DROP TABLE IF EXISTS test_guard_source;
DROP TABLE IF EXISTS test_guard_target;

DELETE FROM audit_log
WHERE procedure_name = 'insert_update_delete_sales'
  AND execution_status = 'FAILED'
  AND error_message LIKE '%test_guard_source%';

-- An empty source and a target with one row
CREATE TABLE test_guard_source (LIKE staging_sales);
CREATE TABLE test_guard_target (LIKE staging_sales);

INSERT INTO test_guard_target
    (sale_id, product_name, quantity, price, sale_date)
VALUES
    (1, 'Guard Product', 1, 1.00, '2026-01-01');

-- The guard call: this must raise an error
CALL insert_update_delete_sales(
    p_source => 'test_guard_source',
    p_target => 'test_guard_target'
);

-- Check: exactly one FAILED row with the guard message, target untouched
DO $$
DECLARE
    v_count   INTEGER;
    v_message TEXT;
    v_target  INTEGER;
BEGIN
    SELECT COUNT(*), MAX(error_message)
    INTO v_count, v_message
    FROM audit_log
    WHERE procedure_name = 'insert_update_delete_sales'
      AND execution_status = 'FAILED'
      AND error_message LIKE '%test_guard_source%';

    SELECT COUNT(*) INTO v_target FROM test_guard_target;

    IF v_count <> 1 THEN
        RAISE EXCEPTION 'FAIL: guard test, expected 1 FAILED row in audit_log, found %', v_count;
    END IF;

    IF v_message <> 'Source table public.test_guard_source is empty - nothing was changed' THEN
        RAISE EXCEPTION 'FAIL: guard test, unexpected message: %', v_message;
    END IF;

    IF v_target <> 1 THEN
        RAISE EXCEPTION 'FAIL: guard test, target was changed (% row(s) left)', v_target;
    END IF;

    RAISE NOTICE 'PASS: guard test - target kept its row, FAILED row written';
END;
$$;

-- Clean up everything created by Part 2
DELETE FROM audit_log
WHERE procedure_name = 'insert_update_delete_sales'
  AND execution_status = 'FAILED'
  AND error_message LIKE '%test_guard_source%';

DROP TABLE IF EXISTS test_guard_source;
DROP TABLE IF EXISTS test_guard_target;
