-- INCREMENTAL LOAD (dynamic): loads only the rows of the source table whose
-- version is newer than the last processed version saved in load_config.
-- Changed rows are updated, new rows are inserted.
-- Parameters (all have defaults):
--   p_source  = source table, p_target = target table,
--   p_schema  = schema of both tables, p_key = key column,
--   p_process = process_name of the row in load_config,
--   p_version = version column in the source table.
-- Column names are read from information_schema.columns of the target table.
-- Writes SUCCESS or FAILED to audit_log.

-- The old version had no parameters. Drop it, otherwise two versions
-- exist side by side and the call fails with "procedure is not unique".
DROP PROCEDURE IF EXISTS incremental_load_sales();

CREATE OR REPLACE PROCEDURE incremental_load_sales(
    p_source  TEXT DEFAULT 'landing_sales',
    p_target  TEXT DEFAULT 'staging_sales',
    p_schema  TEXT DEFAULT 'public',
    p_key     TEXT DEFAULT 'sale_id',
    p_process TEXT DEFAULT 'incremental_sales',
    p_version TEXT DEFAULT 'change_version'
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_columns        TEXT;
    v_source_columns TEXT;
    v_set_list       TEXT;
    v_last_version   INTEGER;
    v_new_version    INTEGER;
    v_rows_updated   INTEGER := 0;
    v_rows_inserted  INTEGER := 0;
    v_error_message  TEXT;
BEGIN
    BEGIN
        -- Column lists of the target table
        SELECT string_agg(quote_ident(column_name), ', ' ORDER BY ordinal_position),
               string_agg('l.' || quote_ident(column_name), ', ' ORDER BY ordinal_position),
               string_agg(quote_ident(column_name) || ' = l.' || quote_ident(column_name),
                          ', ' ORDER BY ordinal_position)
                   FILTER (WHERE column_name <> p_key)
        INTO v_columns, v_source_columns, v_set_list
        FROM information_schema.columns
        WHERE table_schema = p_schema
          AND table_name = p_target;

        IF v_columns IS NULL THEN
            RAISE EXCEPTION 'Target table %.% not found', p_schema, p_target;
        END IF;

        -- Read and lock the last processed version
        SELECT last_processed_version
        INTO STRICT v_last_version
        FROM load_config
        WHERE process_name = p_process
        FOR UPDATE;

        -- Find the newest available version in the source table
