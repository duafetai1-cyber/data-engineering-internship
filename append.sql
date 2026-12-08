
CREATE OR REPLACE PROCEDURE append_sales()
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows_loaded INTEGER := 0;
    v_error_message TEXT;
BEGIN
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

        GET DIAGNOSTICS v_rows_loaded = ROW_COUNT;

    EXCEPTION WHEN OTHERS THEN
        GET STACKED DIAGNOSTICS
            v_error_message = MESSAGE_TEXT;

        INSERT INTO audit_log
            (procedure_name, execution_status,
             rows_loaded, error_message)
        VALUES
            ('append_sales', 'FAILED', 0, v_error_message);

        RAISE NOTICE 'Append failed: %', v_error_message;
        RETURN;
    END;

    INSERT INTO audit_log
        (procedure_name, execution_status,
         rows_loaded, error_message)
    VALUES
        ('append_sales', 'SUCCESS', v_rows_loaded, NULL);
END;
$$;
