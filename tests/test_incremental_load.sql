-- Test data: Keyboard sale
-- Already inserted into our practice database.
-- Do not execute this INSERT again with the same sale_id.

INSERT INTO landing_sales
    (sale_id, product_name, quantity, price, sale_date)
VALUES
    (9, 'Keyboard', 1, 75.00, '2026-11-09');

-- Execute incremental load
CALL incremental_load_sales();

-- Verify the Keyboard record
SELECT *
FROM staging_sales
WHERE sale_id = 9;

-- Check audit results
SELECT *
FROM audit_log
ORDER BY audit_id DESC;
