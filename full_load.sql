
CREATE PROCEDURE full_load_sales()
LANGUAGE plpgsql
AS $$
BEGIN
    DELETE FROM staging_sales;

    INSERT INTO staging_sales
        (sale_id, product_name, quantity, price, sale_date)
    SELECT
        sale_id,
        product_name,
        quantity,
        price,
        sale_date
    FROM landing_sales;
END;
$$;

SELECT *
FROM staging_sales
ORDER BY sale_id;

SELECT current_database();