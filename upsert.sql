
CREATE OR REPLACE PROCEDURE upsert_sales()
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows_updated INTEGER := 0;
    v_rows_inserted INTEGER := 0;
    v_error_message TEXT;
BEGIN
    BEGIN
        -- 1. Update existing sales
        UPDATE staging_sales AS s
        SET
            product_name = l.product_name,
            quantity = l.quantity,
            price = l.price,
            sale_date = l.sale_date
        FROM landing_sales AS l
        WHERE s.sale_id = l.sale_id;

        GET DIAGNOSTICS v_rows_updated = ROW_COUNT;

        -- 2. Insert new sales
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

        GET DIAGNOSTICS v_rows_inserted = ROW_COUNT;

    EXCEPTION WHEN OTHERS THEN
        GET STACKED DIAGNOSTICS
            v_error_message = MESSAGE_TEXT;

        INSERT INTO audit_log
            (procedure_name, execution_status,
             rows_loaded, error_message)
        VALUES
            ('upsert_sales', 'FAILED',
             0, v_error_message);

        RAISE NOTICE 'Upsert failed: %',
            v_error_message;
        RETURN;
    END;

    -- 3. Log successful execution
    INSERT INTO audit_log
        (procedure_name, execution_status,
         rows_loaded, error_message)
    VALUES
        ('upsert_sales', 'SUCCESS',
         v_rows_updated + v_rows_inserted, NULL);
END;
$$;

CALL upsert_sales();

SELECT *
FROM staging_sales
ORDER BY sale_id;

SELECT *
FROM audit_log
ORDER BY audit_id DESC;

