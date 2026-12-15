
# Change Version Management

## Purpose

The `change_version` column in `landing_sales` identifies
new or modified records for incremental loading.

## Current Implementation

- The default value of `change_version` is 1.
- No database trigger automatically increments the version.
- During Phase 1 testing, change versions were assigned manually.
- The `incremental_load_sales()` procedure uses
  `load_config.last_processed_version` to identify changes.

## Example: Inserting a New Version

During testing, we inserted a new sale with version 4:

```sql
INSERT INTO landing_sales
    (sale_id, product_name, quantity, price,
     sale_date, change_version)
VALUES
    (9002, 'Test Mouse', 1, 25.00,
     CURRENT_DATE, 4);
```

## Verification Queries

Check existing versions:

```sql
SELECT sale_id, product_name, price, change_version
FROM landing_sales
ORDER BY change_version, sale_id;
```

Check whether triggers exist:

```sql
SELECT trigger_name, event_manipulation, action_statement
FROM information_schema.triggers
WHERE event_object_schema = 'public'
  AND event_object_table = 'landing_sales';
```

Check the default version:

```sql
SELECT column_name, column_default
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'landing_sales'
  AND column_name = 'change_version';
```

## Limitations

The default value does not automatically increase when
existing records are updated.

The current incremental loading implementation depends
on the source data being assigned appropriate versions.

In a production environment, a reliable change-tracking
mechanism would be required to avoid missing updates.

## Future Improvements

Possible improvements include:

- Automatic version assignment through an ingestion process.
- Database triggers for tracking changes.
- Handling multiple versions of the same sale.
- Tracking deleted records during incremental loading.
