-- APPEND (dynamic): adds only NEW rows from the source table to the target table.
-- Rows whose key already exists in the target are never changed.
-- Parameters (all have defaults):
--   p_source = source table, p_target = target table,
--   p_schema = schema of both tables, p_key = key column.
-- Column names are read from information_schema.columns of the target table.
-- Writes SUCCESS or FAILED to audit_log.

-- The old version had no parameters. Drop it, otherwise two versions
-- exist side by side and CALL append_sales() fails with "procedure is not unique".
DROP PROCEDURE IF EXISTS append_sales();

CREATE OR REPLACE PROCEDURE append_sales(
    p_source TEXT DEFAULT 'landing_sales',
    p_target TEXT DEFAULT 'staging_sales',
    p_schema TEXT DEFAULT 'public',
    p_key    TEXT DEFAULT 'sale_id'
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_columns        TEXT;
    v_source_columns TEXT;
    v_rows_loaded    INTEGER := 0;
    v_error_message  TEXT;
    v_sqlstate      TEXT;
BEGIN
    BEGIN
        -- Column list of the target table (plain and with the prefix l.)
        SELECT string_agg(quote_ident(column_name), ', ' ORDER BY ordinal_position),
               string_agg('l.' || quote_ident(column_name), ', ' ORDER BY ordinal_position)
        INTO v_columns, v_source_columns
        FROM information_schema.columns
        WHERE table_schema = p_schema
          AND table_name = p_target;

        IF v_columns IS NULL THEN
            RAISE EXCEPTION 'Target table %.% not found', p_schema, p_target;
        END IF;

        -- Insert only the rows whose key is not in the target yet
        EXECUTE format(
            'INSERT INTO %I.%I (%s)
             SELECT %s
             FROM %I.%I AS l
             LEFT JOIN %I.%I AS s ON l.%I = s.%I
             WHERE s.%I IS NULL',
            p_schema, p_target, v_columns,
            v_source_columns,
            p_schema, p_source,
            p_schema, p_target, p_key, p_key,
            p_key
        );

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
            (procedure_name, execution_status, rows_loaded, error_message)
        VALUES
            ('append_sales', 'FAILED', 0, v_error_message);

        COMMIT;

        RAISE EXCEPTION '%', v_error_message USING ERRCODE = v_sqlstate;
    END IF;

    INSERT INTO audit_log
        (procedure_name, execution_status, rows_loaded, error_message)
    VALUES
        ('append_sales', 'SUCCESS', v_rows_loaded, NULL);
END;
$$;
