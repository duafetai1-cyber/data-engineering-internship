UPDATE landing_sales
SET price = 750.00
WHERE sale_id = 1;

INSERT INTO landing_sales
    (sale_id, product_name, quantity, price, sale_date)
VALUES
    (5, 'Headphones', 2, 60.00, '2026-11-05');

SELECT *
FROM landing_sales
ORDER BY sale_id;

CREATE PROCEDURE upsert_sales()
LANGUAGE plpgsql
AS $$
BEGIN

    -- Update existing sales
    UPDATE staging_sales AS s
    SET
        product_name = l.product_name,
        quantity = l.quantity,
        price = l.price,
        sale_date = l.sale_date
    FROM landing_sales AS l
    WHERE s.sale_id = l.sale_id;

    -- Insert new sales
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

END;
$$;

CALL upsert_sales();

SELECT *
FROM staging_sales
ORDER BY sale_id;

SELECT current_database();