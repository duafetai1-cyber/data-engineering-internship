-- ============================================
-- APPEND INTEGRATION TEST
-- Run ONLY in internship_setup_test
-- ============================================

BEGIN;
DO $$
BEGIN
    IF current_database() <> 'internship_setup_test' THEN
        RAISE EXCEPTION 'Wrong database: %. Run only in internship_setup_test.', current_database();
    END IF;
END;
$$;
-- Prepare clean test data
TRUNCATE TABLE landing_sales, staging_sales, audit_log;

-- Existing record in Staging
INSERT INTO staging_sales
    (sale_id, product_name, quantity, price, sale_date)
VALUES
    (101, 'Existing Laptop', 1, 700.00, CURRENT_DATE);

-- One existing ID and one new ID in Landing
INSERT INTO landing_sales
    (sale_id, product_name, quantity, price, sale_date)
VALUES
    (101, 'Changed Laptop', 1, 900.00, CURRENT_DATE),
    (102, 'New Mouse', 2, 25.00, CURRENT_DATE);

-- First execution: should insert only ID 102
CALL append_sales();

-- Second execution: should insert no additional rows
CALL append_sales();

-- Automatic PASS/FAIL checks
DO $$
BEGIN

    -- Check total rows
    IF (SELECT COUNT(*) FROM staging_sales) <> 2 THEN
        RAISE EXCEPTION 'FAIL: Incorrect row count';
    END IF;

    -- Existing record must remain unchanged
    IF NOT EXISTS (
        SELECT 1
        FROM staging_sales
        WHERE sale_id = 101
          AND price = 700.00
          AND product_name = 'Existing Laptop'
    ) THEN
        RAISE EXCEPTION 'FAIL: Existing record was modified';
    END IF;

    -- New record must be inserted
    IF NOT EXISTS (
        SELECT 1
        FROM staging_sales
        WHERE sale_id = 102
          AND price = 25.00
          AND product_name = 'New Mouse'
    ) THEN
        RAISE EXCEPTION 'FAIL: New record was not inserted';
    END IF;

    -- Check audit logging for both executions
    IF (
        SELECT COUNT(*)
        FROM audit_log
        WHERE procedure_name = 'append_sales'
          AND execution_status = 'SUCCESS'
    ) <> 2 THEN
        RAISE EXCEPTION 'FAIL: Audit logging incorrect';
    END IF;

    RAISE NOTICE 'PASS: Append integration test';

END;
$$;

-- Restore original database state
ROLLBACK;
