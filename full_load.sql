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
    v_sqlstate      TEXT;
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
        -- Only remember the error here. Everything done inside this block
        -- is rolled back, so the audit row must be written outside of it.
        GET STACKED DIAGNOSTICS v_error_message = MESSAGE_TEXT,
                                v_sqlstate = RETURNED_SQLSTATE;
    END;

    -- Failure: log it, save the log row with COMMIT, then raise the error
    -- so that the caller can see that the run failed.
    IF v_error_message IS NOT NULL THEN
        INSERT INTO audit_log
            (procedure_name, execution_status,
