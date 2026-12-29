# Data Engineering Internship - Phase 1

SQL data warehouse load methods implemented as PostgreSQL stored procedures (PL/pgSQL).
All procedures are dynamic: source table, target table and schema are parameters with defaults,
and the column list is read from the target table. The key column is a parameter where it is needed.

## Databases

- `internship_db` - main database for the project.
- `internship_setup_test` - clean database where the setup and all tests are run.
  Every test checks the database name and refuses to run anywhere else.

## Tables

| Table | Purpose |
|---|---|
| `landing_sales` | Source table (columns: sale_id, product_name, quantity, price, sale_date, change_version) |
| `staging_sales` | Target table |
| `load_config` | Stores the last processed `change_version` per process (used by Incremental Load) |
| `audit_log` | One row per procedure run: name, status (SUCCESS or FAILED), rows loaded, error message |

## Setup order

Run the files in this order, in the same database:

1. **DDL** - `ddl/01_create_tables.sql` creates the tables and the seed row in `load_config`.
   (`ddl/02_change_version_notes.md` explains the `change_version` column.)
2. **Procedures** - run each file once:
   `full_load.sql`, `append.sql`, `upsert.sql`, `insert_update_delete.sql`, `incremental_load.sql`.
3. **Tests** - run every file in `tests/` (see "Running the tests").

`audit_logging.sql` only contains a useful query for reading the audit log.

## Stored procedures and parameters

All parameters have defaults, so `CALL procedure_name();` works for the standard tables.

| Procedure | What it does | Parameters (defaults) |
|---|---|---|
| `full_load_sales` | Deletes the target and reloads it with all source rows | `p_source` ('landing_sales'), `p_target` ('staging_sales'), `p_schema` ('public') |
| `append_sales` | Inserts source rows that are missing in the target | `p_source`, `p_target`, `p_schema`, `p_key` ('sale_id') |
| `upsert_sales` | Updates existing rows and inserts missing rows | `p_source`, `p_target`, `p_schema`, `p_key` |
| `insert_update_delete_sales` | Makes the target match the source: insert, update and delete | `p_source`, `p_target`, `p_schema`, `p_key` |
| `incremental_load_sales` | Processes only rows with a newer `change_version` than the last run | `p_source`, `p_target`, `p_schema`, `p_key`, `p_process` ('incremental_sales'), `p_version` ('change_version') |

Example with another pair of tables:

```sql
CALL upsert_sales(p_source => 'test_source_sales', p_target => 'test_target_sales');
```

Guard: `insert_update_delete_sales` stops with an error if the source table is empty,
so it never deletes everything in the target. The failure is written to `audit_log`
and the error is raised to the caller.

## Auditing and error handling

Every procedure writes one row to `audit_log` per run (SUCCESS or FAILED, with row count and error message).

If something fails:

1. The work of that run is rolled back (the exception block undoes it).
2. A FAILED row is written to `audit_log` and saved with `COMMIT`.
3. The original error is raised again with its original error code, so the caller sees that the run failed.

Only the failure path uses `COMMIT`. The success path has no `COMMIT`.

Trade-off: because of this `COMMIT`, the procedures must be called as a top-level `CALL` statement.
If a caller wraps the call in an open transaction (for example `BEGIN; CALL ...; ROLLBACK;`,
a `DO` block, or DBeaver in manual commit mode), the procedure fails with
`invalid transaction termination`.

## Running the tests

1. Open DBeaver and connect to the database `internship_setup_test`
   (the toolbar must show `public@internship_setup_test`).
2. Open a file from `tests/` in a SQL script and run the whole script in script mode
   (Option+X on Mac, Alt+X on Windows). Do not use Cmd+Enter on a whole file: it sends the
   file as one statement.
3. Open the Output panel. A passing test prints `PASS: ...`. A failing test stops with `FAIL: ...`.
   (`test_incremental_load.sql` shows its result as a PASS row in the result tab.)

Each success test runs inside `BEGIN; ... ROLLBACK;`, so it leaves no data behind.

Failure tests (`test_failure.sql` and Part 2 of `test_insert_update_delete.sql`) call a procedure
that fails on purpose. They cannot run inside `BEGIN ... ROLLBACK`, because the procedure commits
its FAILED audit row. The `CALL` runs as a normal statement and DBeaver shows an error dialog on it:
click **Skip** (not "Skip all"). The test then checks that exactly one FAILED row exists with the
expected message and deletes it, so nothing stays behind.

| Test file | What it checks |
|---|---|
| `test_full_load.sql` | Full Load |
| `test_append.sql` | Append |
| `test_upsert.sql` | Upsert |
| `test_insert_update_delete.sql` | Insert, update, delete (Part 1) and the empty-source guard (Part 2) |
| `test_incremental_load.sql` | Incremental Load (repeatable) |
| `test_different_tables.sql` | A procedure called with a different pair of tables |
| `test_failure.sql` | A call with a wrong table name: error is raised and one FAILED row is logged |

## Branch and pull request workflow

1. Update `main` and create a new branch for one change, for example `phase1/dynamic-append`.
2. Make the change and commit it on that branch with a clear message.
3. Open a pull request into `main` with a short title and merge it.
4. Start the next change from the updated `main` (one branch per change).
