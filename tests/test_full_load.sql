
-- Full Load Integration Test
-- Run ONLY in internship_setup_test

BEGIN;

DO $$
BEGIN
    IF current_database() <> 'internship_setup_test' THEN
        RAISE EXCEPTION 'Wrong database: %. Run only in internship_setup_test.', current_database();
    END IF;
END;
$$;

-- Prepare test data
TRUNCATE TABLE staging_sales, landing_sales;

INSERT INTO landing_sales
    (sale_id, product_name, quantity, price, sale_date)
VALUES
    (101, 'Test Laptop', 1, 700.00, CURRENT_DATE),
    (102, 'Test Mouse', 2, 25.00, CURRENT_DATE);

-- Old record that Full Load should remove
INSERT INTO staging_sales
    (sale_id, product_name, quantity, price, sale_date)
VALUES
    (999, 'Old Product', 1, 10.00, CURRENT_DATE);

-- Execute Full Load
CALL full_load_sales();

-- Automatic PASS/FAIL checks
DO $$
BEGIN
    IF (SELECT COUNT(*) FROM staging_sales) <> 2 THEN
        RAISE EXCEPTION 'FAIL: Incorrect row count';
    END IF;

    IF EXISTS (
        SELECT sale_id, product_name, quantity, price, sale_date
        FROM landing_sales
        EXCEPT
        SELECT sale_id, product_name, quantity, price, sale_date
        FROM staging_sales
    )
    OR EXISTS (
        SELECT sale_id, product_name, quantity, price, sale_date
        FROM staging_sales
        EXCEPT
        SELECT sale_id, product_name, quantity, price, sale_date
        FROM landing_sales
    ) THEN
        RAISE EXCEPTION 'FAIL: Data mismatch';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM audit_log
        WHERE procedure_name = 'full_load_sales'
          AND execution_status = 'SUCCESS'
          AND rows_loaded = 2
    ) THEN
        RAISE EXCEPTION 'FAIL: Audit log incorrect';
    END IF;
END;
$$;

SELECT 'PASS' AS test_result,
       'Full Load integration test' AS test_name;

-- Restore database to its previous state
ROLLBACK;




