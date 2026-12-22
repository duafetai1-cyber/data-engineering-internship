-- UPSERT INTEGRATION TEST
-- Run ONLY in internship_setup_test

BEGIN;
DO $$
BEGIN
    IF current_database() <> 'internship_setup_test' THEN
        RAISE EXCEPTION 'Wrong database: %. Run only in internship_setup_test.', current_database();
    END IF;
END;
$$;

-- Start with clean test data
TRUNCATE TABLE landing_sales, staging_sales, audit_log;

-- Existing record in Staging
INSERT INTO staging_sales
    (sale_id, product_name, quantity, price, sale_date)
VALUES
    (101, 'Old Laptop', 1, 700.00, CURRENT_DATE);

-- One updated record and one new record
INSERT INTO landing_sales
    (sale_id, product_name, quantity, price, sale_date)
VALUES
    (101, 'Updated Laptop', 2, 900.00, CURRENT_DATE),
    (102, 'New Mouse', 1, 25.00, CURRENT_DATE);

-- Execute Upsert twice
CALL upsert_sales();
CALL upsert_sales();

-- Automatic validation
DO $$
BEGIN

    -- Verify exactly two records
    IF (SELECT COUNT(*) FROM staging_sales) <> 2 THEN
        RAISE EXCEPTION 'FAIL: Incorrect row count';
    END IF;

    -- Verify existing record was updated
    IF NOT EXISTS (
        SELECT 1 FROM staging_sales
        WHERE sale_id = 101
          AND product_name = 'Updated Laptop'
          AND quantity = 2
          AND price = 900.00
    ) THEN
        RAISE EXCEPTION 'FAIL: Existing record not updated';
    END IF;

    -- Verify new record was inserted
    IF NOT EXISTS (
        SELECT 1 FROM staging_sales
        WHERE sale_id = 102
          AND product_name = 'New Mouse'
          AND quantity = 1
          AND price = 25.00
    ) THEN
        RAISE EXCEPTION 'FAIL: New record not inserted';
    END IF;

    -- Verify audit logging
    IF (
        SELECT COUNT(*)
        FROM audit_log
        WHERE procedure_name = 'upsert_sales'
          AND execution_status = 'SUCCESS'
    ) <> 2 THEN
        RAISE EXCEPTION 'FAIL: Audit logging incorrect';
    END IF;

    RAISE NOTICE 'PASS: Upsert integration test';

END;
$$;

ROLLBACK;
