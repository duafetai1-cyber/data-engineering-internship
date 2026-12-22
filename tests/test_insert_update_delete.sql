
-- ============================================
-- INSERT, UPDATE, DELETE - Integration Test
-- Run ONLY in internship_setup_test
-- ============================================

-- Prerequisites:
-- landing_sales and staging_sales must exist.
-- insert_update_delete_sales() must be created.
-- Run in a dedicated test environment.
-- Execute the entire script in order.

BEGIN;
DO $$
BEGIN
    IF current_database() <> 'internship_setup_test' THEN
        RAISE EXCEPTION 'Wrong database: %. Run only in internship_setup_test.', current_database();
    END IF;
END;
$$;
-- 1. INSERT TEST
-- Create a temporary test sale in landing.

DELETE FROM landing_sales WHERE sale_id = 9001;
DELETE FROM staging_sales WHERE sale_id = 9001;

INSERT INTO landing_sales
    (sale_id, product_name, quantity, price, sale_date)
VALUES
    (9001, 'Test Keyboard', 1, 75.00, '2026-11-09');

CALL insert_update_delete_sales();

-- Verify insertion
SELECT 'INSERT TEST' AS test_name,
       COUNT(*) AS matching_records
FROM staging_sales
WHERE sale_id = 9001
  AND product_name = 'Test Keyboard'
  AND price = 75.00;

-- 2. UPDATE TEST
-- Change the source price.

UPDATE landing_sales
SET price = 65.00
WHERE sale_id = 9001;

CALL insert_update_delete_sales();

-- Verify update
SELECT 'UPDATE TEST' AS test_name,
       COUNT(*) AS matching_records
FROM staging_sales
WHERE sale_id = 9001
  AND price = 65.00;

-- 3. DELETE TEST
-- Remove the sale from the source.

DELETE FROM landing_sales
WHERE sale_id = 9001;

CALL insert_update_delete_sales();

-- Verify deletion
SELECT 'DELETE TEST' AS test_name,
       COUNT(*) AS remaining_records
FROM staging_sales
WHERE sale_id = 9001;

-- 4. FINAL CONSISTENCY CHECK
SELECT COUNT(*) AS mismatched_records
FROM landing_sales AS l
FULL OUTER JOIN staging_sales AS s
    ON l.sale_id = s.sale_id
WHERE l.sale_id IS NULL
   OR s.sale_id IS NULL
   OR ROW(l.product_name, l.quantity, l.price, l.sale_date)
      IS DISTINCT FROM
      ROW(s.product_name, s.quantity, s.price, s.sale_date);

-- Undo all test changes
ROLLBACK;
