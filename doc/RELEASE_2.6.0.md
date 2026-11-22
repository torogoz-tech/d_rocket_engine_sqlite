# d_rocket_engine_sqlite 2.6.0 — implementation status

This release candidate keeps the LINQ/ORM scope SQLite-only and adds explicit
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

The package has not been pushed or published. Its compatibility matrix will be
verified after the coordinated 2.6.0 artifacts are available.
