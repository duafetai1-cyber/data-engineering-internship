DROP PROCEDURE IF EXISTS full_load_sales();

CREATE OR REPLACE PROCEDURE full_load_sales(
    p_source TEXT DEFAULT 'landing_sales',
    p_target TEXT DEFAULT 'staging_sales',
    p_schema TEXT DEFAULT 'public'
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_columns TEXT;
    v_rows_loaded INTEGER := 0;
    v_error_message TEXT;
BEGIN
    BEGIN
        -- Get the column names from the target table
        SELECT string_agg(quote_ident(column_name), ', '
                          ORDER BY ordinal_position)
        INTO v_columns
        FROM information_schema.columns
        WHERE table_schema = p_schema
          AND table_name = p_target;

        IF v_columns IS NULL THEN
            RAISE EXCEPTION 'No columns found for %.%', p_schema, p_target;
        END IF;

        EXECUTE format('DELETE FROM %I.%I', p_schema, p_target);

        EXECUTE format(
            'INSERT INTO %I.%I (%s) SELECT %s FROM %I.%I',
            p_schema, p_target, v_columns,
            v_columns, p_schema, p_source);

        GET DIAGNOSTICS v_rows_loaded = ROW_COUNT;

    EXCEPTION WHEN OTHERS THEN
        GET STACKED DIAGNOSTICS v_error_message = MESSAGE_TEXT;

        INSERT INTO audit_log
            (procedure_name, execution_status, rows_loaded, error_message)
        VALUES
            ('full_load_sales', 'FAILED', 0, v_error_message);

        RAISE NOTICE 'Full Load failed: %', v_error_message;
        RETURN;
    END;

    INSERT INTO audit_log
        (procedure_name, execution_status, rows_loaded, error_message)
    VALUES
        ('full_load_sales', 'SUCCESS', v_rows_loaded, NULL);
END;
$$;
