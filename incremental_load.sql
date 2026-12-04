
CREATE OR REPLACE PROCEDURE incremental_load_sales()
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows_loaded INTEGER := 0;
    v_error_message TEXT;
BEGIN
    BEGIN
        -- Insert only sales not already in staging
        INSERT INTO staging_sales
            (sale_id, product_name, quantity, price, sale_date)
        SELECT
            l.sale_id,
            l.product_name,
            l.quantity,
            l.price,
            l.sale_date
        FROM landing_sales AS l
        WHERE NOT EXISTS (
            SELECT 1
            FROM staging_sales AS s
            WHERE s.sale_id = l.sale_id
        );

        GET DIAGNOSTICS v_rows_loaded = ROW_COUNT;

    EXCEPTION WHEN OTHERS THEN
        GET STACKED DIAGNOSTICS
            v_error_message = MESSAGE_TEXT;

        INSERT INTO audit_log
            (procedure_name, execution_status,
             rows_loaded, error_message)
        VALUES
            ('incremental_load_sales', 'FAILED',
             0, v_error_message);

        RAISE NOTICE 'Incremental load failed: %',
            v_error_message;
        RETURN;
    END;

    INSERT INTO audit_log
        (procedure_name, execution_status,
         rows_loaded, error_message)
    VALUES
        ('incremental_load_sales', 'SUCCESS',
         v_rows_loaded, NULL);
END;
$$;
