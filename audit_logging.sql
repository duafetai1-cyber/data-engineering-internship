-- AUDIT LOG: useful query.
-- The audit_log table is created in ddl/01_create_tables.sql.
-- Every load procedure writes one row per run:
-- procedure name, SUCCESS or FAILED, rows loaded and error message.

SELECT * FROM audit_log ORDER BY audit_id DESC;
