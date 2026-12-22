-- Incremental Load Integration Test
-- Run ONLY in internship_setup_test

BEGIN;

DO $$
BEGIN
    IF current_database() <> 'internship_setup_test' THEN
        RAISE EXCEPTION 'Wrong database: %. Run only in internship_setup_test.', current_database();
    END IF;
END;
$$;

-- Start clean and reset the version counter to 0
TRUNCATE TABLE staging_sales, landing_sales, audit_log;

INSERT INTO load_config (process_name, last_processed_version)
VALUES ('incremental_sales', 0)
ON CONFLICT (process_name) DO UPDATE SET last_processed_version = 0;

-- Run 1: a new sale in Landing (version 1)
INSERT INTO landing_sales
    (sale_id, product_name, quantity, price, sale_date, change_version)
VALUES
    (9, 'Keyboard', 1, 75.00, '2026-11-09', 1);

CALL incremental_load_sales();

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM staging_sales WHERE sale_id = 9 AND price = 75.00) THEN
        RAISE EXCEPTION 'FAIL: Run 1 - sale 9 should be in Staging with price 75';
    END IF;
END;
$$;

-- Run 2: the price changes in Landing (version 2)
UPDATE landing_sales
SET price = 80.00, change_version = 2
WHERE sale_id = 9;

CALL incremental_load_sales();

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM staging_sales WHERE sale_id = 9 AND price = 80.00) THEN
        RAISE EXCEPTION 'FAIL: Run 2 - Staging should now have price 80';
    END IF;
END;
$$;

-- Run 3: nothing changed, so nothing should be loaded
CALL incremental_load_sales();

DO $$
DECLARE
    v_status TEXT;
    v_rows INTEGER;
BEGIN
    SELECT execution_status, rows_loaded INTO v_status, v_rows
    FROM audit_log
    ORDER BY audit_id DESC
    LIMIT 1;

    IF v_status <> 'SUCCESS' OR v_rows <> 0 THEN
        RAISE EXCEPTION 'FAIL: Run 3 - expected SUCCESS with 0 rows, got % with % rows', v_status, v_rows;
    END IF;
END;
$$;

SELECT 'PASS' AS test_result,
       'Incremental Load integration test' AS test_name;

-- Restore database to its previous state
ROLLBACK;
