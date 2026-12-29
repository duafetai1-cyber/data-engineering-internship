-- ============================================
-- FAILURE TEST - wrong table name
-- Run ONLY in internship_setup_test
-- ============================================
-- Checks that a call with a table that does not exist:
--   1. raises an error to the caller (a red error appears on the CALL), and
--   2. writes exactly one FAILED row to audit_log.
-- The procedure commits the FAILED row, so this test cannot run inside
-- BEGIN ... ROLLBACK. The CALL is a normal top-level statement. The test
-- deletes only its own audit row, at the start and at the end.
-- Run with Option+X (script mode). When DBeaver shows the error on the CALL,
-- click Skip (not "Skip all"); the rest of the script then continues.

-- Database guard
DO $$
BEGIN
    IF current_database() <> 'internship_setup_test' THEN
        RAISE EXCEPTION 'Wrong database: %. Run this test only in internship_setup_test.', current_database();
    END IF;
END;
$$;

-- Clean up leftovers of an earlier run (only rows created by this test)
DELETE FROM audit_log
WHERE procedure_name = 'full_load_sales'
  AND execution_status = 'FAILED'
  AND error_message LIKE '%no_such_table%';

-- The failing call: this must raise an error
CALL full_load_sales(p_source => 'no_such_table');

-- Check: exactly one FAILED row with the expected message
DO $$
DECLARE
    v_count   INTEGER;
    v_message TEXT;
    v_rows    INTEGER;
BEGIN
    SELECT COUNT(*), MAX(error_message), MAX(rows_loaded)
    INTO v_count, v_message, v_rows
    FROM audit_log
    WHERE procedure_name = 'full_load_sales'
      AND execution_status = 'FAILED'
      AND error_message LIKE '%no_such_table%';

    IF v_count <> 1 THEN
        RAISE EXCEPTION 'FAIL: expected 1 FAILED row in audit_log, found %', v_count;
    END IF;

    IF v_rows <> 0 THEN
        RAISE EXCEPTION 'FAIL: expected rows_loaded = 0, found %', v_rows;
    END IF;

    RAISE NOTICE 'PASS: failure test - FAILED row written, message: %', v_message;
END;
$$;

-- Clean up the audit row created by this test
DELETE FROM audit_log
WHERE procedure_name = 'full_load_sales'
  AND execution_status = 'FAILED'
  AND error_message LIKE '%no_such_table%';
