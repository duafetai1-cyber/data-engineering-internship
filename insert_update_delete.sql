
-- Synchronize staging_sales with landing_sales
-- IMPORTANT: landing_sales must contain the complete
-- set of sales that should exist in staging_sales.

CREATE OR REPLACE PROCEDURE insert_update_delete_sales()
LANGUAGE plpgsql
AS $$
BEGIN
    -- 1. UPDATE existing sales
    UPDATE staging_sales AS s
    SET
        product_name = l.product_name,
        quantity = l.quantity,
        price = l.price,
        sale_date = l.sale_date
    FROM landing_sales AS l
    WHERE s.sale_id = l.sale_id;

    -- 2. INSERT new sales
    INSERT INTO staging_sales
        (sale_id, product_name, quantity, price, sale_date)
    SELECT
        l.sale_id,
        l.product_name,
        l.quantity,
        l.price,
        l.sale_date
    FROM landing_sales AS l
    LEFT JOIN staging_sales AS s
        ON l.sale_id = s.sale_id
    WHERE s.sale_id IS NULL;

    -- 3. DELETE sales removed from landing
    DELETE FROM staging_sales AS s
    WHERE NOT EXISTS (
        SELECT 1
        FROM landing_sales AS l
        WHERE l.sale_id = s.sale_id
    );
END;
$$;
