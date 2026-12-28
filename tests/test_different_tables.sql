-- ============================================
-- DIFFERENT TABLES - Integration Test
-- Run ONLY in internship_setup_test
-- ============================================
-- Calls upsert_sales with a different source/target pair
-- (test_source_sales -> test_target_sales) and checks that
-- only those two tables change and staging_sales stays untouched.
-- The test tables are created inside the transaction and removed by ROLLBACK.

BEGIN;

DO $$
BEGIN
    IF current_database() <> 'internship_setup_test' THEN
        RAISE EXCEPTION 'Wrong database: %. Run only in internship_setup_test.', current_database();
    END IF;
END;
$$;

CREATE TABLE test_source_sales (LIKE staging_sales);
CREATE TABLE test_target_sales (LIKE staging_sales);

-- Source: sale 1 has a new price, sale 2 is new
INSERT INTO test_source_sales
    (sale_id, product_name, quantity, price, sale_date)
VALUES
    (1, 'Test Keyboard', 1, 80.00, '2026-11-09'),
    (2, 'Test Mouse',    2, 20.00, '2026-11-09');

-- Target: only sale 1 with the old price
INSERT INTO test_target_sales
    (sale_id, product_name, quantity, price, sale_date)
VALUES
    (1, 'Test Keyboard', 1, 75.00, '2026-11-09');

DO $$
DECLARE
    v_staging_before INTEGER;
    v_staging_after  INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_staging_before FROM staging_sales;

    CALL upsert_sales(
        p_source => 'test_source_sales',
        p_target => 'test_target_sales'
    );

    SELECT COUNT(*) INTO v_staging_after FROM staging_sales;

    IF (SELECT COUNT(*) FROM test_target_sales) <> 2 THEN
        RAISE EXCEPTION 'FAIL: DIFFERENT TABLES TEST (target should have 2 rows)';
    END IF;
    IF (SELECT price FROM test_target_sales WHERE sale_id = 1) <> 80.00 THEN
        RAISE EXCEPTION 'FAIL: DIFFERENT TABLES TEST (sale 1 was not updated)';
    END IF;
    IF (SELECT COUNT(*) FROM test_target_sales WHERE sale_id = 2) <> 1 THEN
        RAISE EXCEPTION 'FAIL: DIFFERENT TABLES TEST (sale 2 was not inserted)';
    END IF;
    IF v_staging_after <> v_staging_before THEN
        RAISE EXCEPTION 'FAIL: DIFFERENT TABLES TEST (staging_sales was changed)';
    END IF;

    RAISE NOTICE 'PASS: DIFFERENT TABLES TEST';
END;
$$;

ROLLBACK;-- ============================================
-- DIFFERENT TABLES - Integration Test
-- Run ONLY in internship_setup_test
-- ============================================
-- Calls upsert_sales with a different source/target pair
-- (test_source_sales -> test_target_sales) and checks that
-- only those two tables change and staging_sales stays untouched.
-- The test tables are created inside the transaction and removed by ROLLBACK.

BEGIN;

DO $$
BEGIN
    IF current_database() <> 'internship_setup_test' THEN
        RAISE EXCEPTION 'Wrong database: %. Run only in internship_setup_test.', current_database();
    END IF;
END;
$$;

CREATE TABLE test_source_sales (LIKE staging_sales);
CREATE TABLE test_target_sales (LIKE staging_sales);

-- Source: sale 1 has a new price, sale 2 is new
INSERT INTO test_source_sales
    (sale_id, product_name, quantity, price, sale_date)
VALUES
    (1, 'Test Keyboard', 1, 80.00, '2026-11-09'),
    (2, 'Test Mouse',    2, 20.00, '2026-11-09');

-- Target: only sale 1 with the old price
INSERT INTO test_target_sales
    (sale_id, product_name, quantity, price, sale_date)
VALUES
    (1, 'Test Keyboard', 1, 75.00, '2026-11-09');

DO $$
DECLARE
    v_staging_before INTEGER;
    v_staging_after  INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_staging_before FROM staging_sales;

    CALL upsert_sales(
        p_source => 'test_source_sales',
        p_target => 'test_target_sales'
    );

    SELECT COUNT(*) INTO v_staging_after FROM staging_sales;

    IF (SELECT COUNT(*) FROM test_target_sales) <> 2 THEN
        RAISE EXCEPTION 'FAIL: DIFFERENT TABLES TEST (target should have 2 rows)';
    END IF;
    IF (SELECT price FROM test_target_sales WHERE sale_id = 1) <> 80.00 THEN
        RAISE EXCEPTION 'FAIL: DIFFERENT TABLES TEST (sale 1 was not updated)';
    END IF;
    IF (SELECT COUNT(*) FROM test_target_sales WHERE sale_id = 2) <> 1 THEN
        RAISE EXCEPTION 'FAIL: DIFFERENT TABLES TEST (sale 2 was not inserted)';
    END IF;
    IF v_staging_after <> v_staging_before THEN
        RAISE EXCEPTION 'FAIL: DIFFERENT TABLES TEST (staging_sales was changed)';
    END IF;

    RAISE NOTICE 'PASS: DIFFERENT TABLES TEST';
END;
$$;

ROLLBACK;-- ============================================
-- DIFFERENT TABLES - Integration Test
-- Run ONLY in internship_setup_test
-- ============================================
-- Calls upsert_sales with a different source/target pair
-- (test_source_sales -> test_target_sales) and checks that
-- only those two tables change and staging_sales stays untouched.
-- The test tables are created inside the transaction and removed by ROLLBACK.

BEGIN;

DO $$
BEGIN
    IF current_database() <> 'internship_setup_test' THEN
        RAISE EXCEPTION 'Wrong database: %. Run only in internship_setup_test.', current_database();
    END IF;
END;
$$;

CREATE TABLE test_source_sales (LIKE staging_sales);
CREATE TABLE test_target_sales (LIKE staging_sales);

-- Source: sale 1 has a new price, sale 2 is new
INSERT INTO test_source_sales
    (sale_id, product_name, quantity, price, sale_date)
VALUES
    (1, 'Test Keyboard', 1, 80.00, '2026-11-09'),
    (2, 'Test Mouse',    2, 20.00, '2026-11-09');

-- Target: only sale 1 with the old price
INSERT INTO test_target_sales
    (sale_id, product_name, quantity, price, sale_date)
VALUES
    (1, 'Test Keyboard', 1, 75.00, '2026-11-09');

DO $$
DECLARE
    v_staging_before INTEGER;
    v_staging_after  INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_staging_before FROM staging_sales;

    CALL upsert_sales(
        p_source => 'test_source_sales',
        p_target => 'test_target_sales'
    );

    SELECT COUNT(*) INTO v_staging_after FROM staging_sales;

    IF (SELECT COUNT(*) FROM test_target_sales) <> 2 THEN
        RAISE EXCEPTION 'FAIL: DIFFERENT TABLES TEST (target should have 2 rows)';
    END IF;
    IF (SELECT price FROM test_target_sales WHERE sale_id = 1) <> 80.00 THEN
        RAISE EXCEPTION 'FAIL: DIFFERENT TABLES TEST (sale 1 was not updated)';
    END IF;
    IF (SELECT COUNT(*) FROM test_target_sales WHERE sale_id = 2) <> 1 THEN
        RAISE EXCEPTION 'FAIL: DIFFERENT TABLES TEST (sale 2 was not inserted)';
    END IF;
    IF v_staging_after <> v_staging_before THEN
        RAISE EXCEPTION 'FAIL: DIFFERENT TABLES TEST (staging_sales was changed)';
    END IF;

    RAISE NOTICE 'PASS: DIFFERENT TABLES TEST';
END;
$$;

ROLLBACK;
