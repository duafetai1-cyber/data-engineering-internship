# Data Engineering Internship – Phase 1

## SQL Data Warehouse Load Methods

This project demonstrates five SQL data loading methods implemented using PostgreSQL and PL/pgSQL.

### Database
- Database: `internship_db`
- Source table: `landing_sales`
- Target table: `staging_sales`
- Configuration table: `load_config`
- Audit table: `audit_log`

### Stored Procedures

1. **Full Load (`full_load_sales`)**
   Replaces the target dataset with all records from Landing.

2. **Upsert (`upsert_sales`)**
   Updates existing records and inserts missing records using JOIN logic.

3. **Append (`append_sales`)**
   Inserts missing records without updating or deleting existing records.

4. **Insert, Update, Delete (`insert_update_delete_sales`)**
   Synchronizes Staging with a complete Landing snapshot, including deletions.

5. **Incremental Load (`incremental_load_sales`)**
   Uses `change_version` and `load_config` to process new and modified records.

### Auditing and Error Handling

Stored procedures use the `audit_log` table to record execution status, affected row counts, and error messages.

### Git Version Control

- Each stored procedure has its own SQL file.
- Changes are tracked using Git commits.
- Five method-specific branches were created.
- Initial development occurred on `main`; method branches were organized afterward.

### Testing

Procedures were tested in DBeaver using sample sales data. Incremental Load was verified by processing version 4 after version 3. Audit records were checked for successful execution.
