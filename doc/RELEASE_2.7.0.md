# d_rocket_engine_sqlite 2.7.0

- Aligns the SQLite engine and migration CLI with d_rocket 2.7.0.
- Preserves SQLite-focused LINQ pushdown, ORM, watch, migration review and
  SQLCipher-compatible contracts.
- Participates in the shared engine compatibility matrix without claiming
  Postgres or Web behavior for the SQLite package.

## Query review

- Adds `SqliteQueryProvider.explainQuery` and `SqliteQueryPlanStep` for
  parameterized `EXPLAIN QUERY PLAN` inspection.
- Adds `migration explain --db <path> --sql <SELECT>` with repeatable
  `--bind` values and a warning that scans, missing indexes and joins require
  developer review before release.
