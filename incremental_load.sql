CREATE OR REPLACE PROCEDURE incremental_load_sales()
LANGUAGE plpgsql
AS $$
DECLARE
    v_last_version INTEGER;
    v_new_version INTEGER;
    v_rows_updated INTEGER := 0;
    v_rows_inserted INTEGER := 0;
    v_error_message TEXT;
BEGIN
    BEGIN
        -- Read and lock the last processed version
        SELECT last_processed_version
        INTO STRICT v_last_version
        FROM load_config
        WHERE process_name = 'incremental_sales'
        FOR UPDATE;

        -- Find the newest available version
        SELECT COALESCE(MAX(change_version), v_last_version)
        INTO v_new_version
        FROM landing_sales;

        -- Update existing changed sales
        UPDATE staging_sales AS s
        SET product_name = l.product_name,
            quantity = l.quantity,
            price = l.price,
            sale_date = l.sale_date
        FROM landing_sales AS l
        WHERE s.sale_id = l.sale_id
          AND l.change_version > v_last_version
          AND l.change_version <= v_new_version;

        GET DIAGNOSTICS v_rows_updated = ROW_COUNT;

        -- Insert new sales
        INSERT INTO staging_sales
            (sale_id, product_name, quantity, price, sale_date)
        SELECT l.sale_id, l.product_name, l.quantity,
               l.price, l.sale_date
        FROM landing_sales AS l
        WHERE l.change_version > v_last_version
          AND l.change_version <= v_new_version
          AND NOT EXISTS (
              SELECT 1
              FROM staging_sales AS s
              WHERE s.sale_id = l.sale_id
          );

        GET DIAGNOSTICS v_rows_inserted = ROW_COUNT;

        -- Save the last successfully processed version
        UPDATE load_config
        SET last_processed_version =
            GREATEST(v_last_version, v_new_version)
        WHERE process_name = 'incremental_sales';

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
         v_rows_updated + v_rows_inserted, NULL);
END;
$$;
