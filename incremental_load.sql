ALTER TABLE landing_sales
ADD COLUMN change_version INTEGER DEFAULT 1;

SELECT *
FROM landing_sales
ORDER BY sale_id;

CREATE TABLE load_config (
    process_name VARCHAR(100) PRIMARY KEY,
    last_processed_version INTEGER NOT NULL
);

INSERT INTO load_config
    (process_name, last_processed_version)
VALUES
    ('incremental_sales', 1);

UPDATE landing_sales
SET
    price = 680.00,
    change_version = 2
WHERE sale_id = 1;

INSERT INTO landing_sales
    (sale_id, product_name, quantity, price,
     sale_date, change_version)
VALUES
    (8, 'Printer', 1, 180.00,
     '2026-11-08', 3);

SELECT
    sale_id,
    product_name,
    price,
    change_version
FROM landing_sales
ORDER BY sale_id;


CREATE PROCEDURE incremental_load_sales()
LANGUAGE plpgsql
AS $$
DECLARE
    v_last_version INTEGER;
    v_new_version INTEGER;
BEGIN

    -- 1. Read the last processed version
    SELECT last_processed_version
    INTO STRICT v_last_version
    FROM load_config
    WHERE process_name = 'incremental_sales'
    FOR UPDATE;

    -- 2. Find the newest available version
    SELECT COALESCE(MAX(change_version),
                    v_last_version)
    INTO v_new_version
    FROM landing_sales;

    -- 3. Update changed records
    UPDATE staging_sales AS s
    SET
        product_name = l.product_name,
        quantity = l.quantity,
        price = l.price,
        sale_date = l.sale_date
    FROM landing_sales AS l
    WHERE s.sale_id = l.sale_id
      AND l.change_version > v_last_version
      AND l.change_version <= v_new_version;

    -- 4. Insert new records
    INSERT INTO staging_sales
        (sale_id, product_name, quantity,
         price, sale_date)
    SELECT
        l.sale_id,
        l.product_name,
        l.quantity,
        l.price,
        l.sale_date
    FROM landing_sales AS l
    LEFT JOIN staging_sales AS s
        ON l.sale_id = s.sale_id
    WHERE s.sale_id IS NULL
      AND l.change_version > v_last_version
      AND l.change_version <= v_new_version;

    -- 5. Save the new watermark
    UPDATE load_config
    SET last_processed_version = v_new_version
    WHERE process_name = 'incremental_sales';

END;
$$;

CALL incremental_load_sales();

SELECT *
FROM staging_sales
ORDER BY sale_id;

SELECT *
FROM load_config;

SELECT current_database();

