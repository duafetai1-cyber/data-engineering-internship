CREATE OR REPLACE PROCEDURE insert_update_delete_sales()
LANGUAGE plpgsql
AS $$
DECLARE
    v_updated INTEGER := 0;
    v_inserted INTEGER := 0;
    v_deleted INTEGER := 0;
    v_error_message TEXT;
BEGIN
    BEGIN
        -- 1. Update existing sales
        UPDATE staging_sales AS s
        SET product_name = l.product_name,
            quantity = l.quantity,
            price = l.price,
            sale_date = l.sale_date
        FROM landing_sales AS l
        WHERE s.sale_id = l.sale_id;

        GET DIAGNOSTICS v_updated = ROW_COUNT;

        -- 2. Insert missing sales
        INSERT INTO staging_sales
            (sale_id, product_name, quantity, price, sale_date)
        SELECT l.sale_id, l.product_name, l.quantity,
               l.price, l.sale_date
        FROM landing_sales AS l
        LEFT JOIN staging_sales AS s
            ON l.sale_id = s.sale_id
        WHERE s.sale_id IS NULL;

        GET DIAGNOSTICS v_inserted = ROW_COUNT;

        -- 3. Delete sales missing from Landing
        DELETE FROM staging_sales AS s
        WHERE NOT EXISTS (
            SELECT 1
            FROM landing_sales AS l
            WHERE l.sale_id = s.sale_id
        );

        GET DIAGNOSTICS v_deleted = ROW_COUNT;

    EXCEPTION WHEN OTHERS THEN
        GET STACKED DIAGNOSTICS
            v_error_message = MESSAGE_TEXT;

        INSERT INTO audit_log
            (procedure_name, execution_status,
             rows_loaded, error_message)
        VALUES
            ('insert_update_delete_sales',
             'FAILED', 0, v_error_message);

        RAISE NOTICE 'Synchronization failed: %',
            v_error_message;
        RETURN;
    END;

    -- Record successful execution
    INSERT INTO audit_log
        (procedure_name, execution_status,
         rows_loaded, error_message)
    VALUES
        ('insert_update_delete_sales',
         'SUCCESS',
         v_updated + v_inserted + v_deleted,
         NULL);
END;
$$;
