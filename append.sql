INSERT INTO landing_sales
    (sale_id, product_name, quantity, price, sale_date)
VALUES
    (6, 'Webcam', 2, 45.00, '2026-11-06');

SELECT *
FROM landing_sales
ORDER BY sale_id;

CREATE PROCEDURE append_sales()
LANGUAGE plpgsql
AS $$
BEGIN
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

CALL append_sales();

SELECT *
FROM staging_sales
ORDER BY sale_id;

SELECT current_database();