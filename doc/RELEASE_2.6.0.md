# d_rocket_engine_sqlite 2.6.0 — implementation status

This release keeps the LINQ/ORM scope SQLite-only and adds explicit
review tooling around schema changes.

## Implemented

- Validated parameterized custom SQL queries.
- Partial INSERT/UPDATE companion statements.
- Extensible `SqliteValueConverter<T>` registrations for decimal, date/time and
  other application values used by parameterized companions.
- Deterministic serialized reads through `SqliteReadQueue`.
- `SqliteMigrationReview` classification of safe versus destructive changes,
  including manual-review guidance for `ALTER TABLE` operations.
- `SqliteReadPool` distributes reads across caller-owned independent SQLite
  providers. Isolate creation remains a host concern because database handles
  cannot be transferred safely by the engine package.

This note records the package's compatibility matrix and validation scope for
the 2.6.0 release line. Publication and repository state are tracked by the
release process rather than this historical feature note.
