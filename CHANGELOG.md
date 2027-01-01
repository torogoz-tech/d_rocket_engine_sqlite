# Changelog

All notable changes to `d_rocket_engine_sqlite` are
documented in this file. Versions follow
[Semantic Versioning](https://semver.org/) and
**lockstep with `d_rocket`** — every
`d_rocket` release ships a paired
`d_rocket_engine_sqlite` release with the same
version number.

## [3.0.2]

### Fixed

* Preserve unsent operations in file-backed databases on identity logout. The linked database closes. Reopen a separate file per authenticated owner. Set `clearPendingOnLogout: true` only to deliberately discard pending work.
* Preserve the original SQLite error when SQLite has already rolled back a transaction, including SQLITE_FULL.
* Use the 3.0.2 core for lossless queue retention, per-operation acknowledgements, checkpoint recovery and LINQ corrections.

## [3.0.1]

### Fixed

* Added live SQLCipher capability detection and `requireEncryption` guards so a
  vanilla SQLite build cannot silently report a password-protected database.
* Applied encryption configuration in the required order, made plain SQLite
  `changePassword` fail explicitly, redacted key material from diagnostics and
  close the provider when opening or migration fails.
* Added same-connection affected-row reporting for async mutations.

### Tests

* Updated encryption assertions to distinguish SQLCipher capability from a
  caller-provided password and retained coverage for key redaction and open
  failure cleanup.

## [3.0.0]

* Removed the unnecessary direct Flutter SDK dependency from the SQLite
  runtime. Flutter-specific secure-storage integrations remain optional.

### Verification scope

* The SQLite engine tests and query-plan/migration checks cover the supported
  runtime contract. SQLCipher and the complete platform matrix are
  environment-specific validation boundaries.

### Added

* Added `selectMapped` and `selectMappedAsync` for typed projections from
  advanced parameterized SQLite queries such as CTEs, windows, FTS, views and
  triggers.
* SQLite query composition now preserves projected values through grouping,
  joins and `selectMany`, and supports aggregate folds after a typed query
  projection.
* Added typed SQLite schema inspection for catalog objects, tables, columns,
  indexes and foreign keys.
* Added atomic `executeBatch` with rollback on the first failed command.
* Added regression coverage for CTEs, window functions, views, triggers and
  FTS5 through parameterized `SqliteQuery` contracts.
* Added optional `IdentitySessionManager` integration to `Db.open` and
  `Db.inMemory`. When configured, logout clears the persistent sync queue and
  closing the database unregisters the lifecycle handler. Existing callers
  without `identity` keep the previous explicit-cleanup behavior.

## [2.7.0] — 2026-12-09

### Compatibility

* Aligned the SQLite engine with the d_rocket 2.7.0 runtime and release
  constraints.
* Preserved SQLite-focused LINQ, ORM, migration review and CLI contracts.

### Added

* Added parameterized `SqliteQueryProvider.explainQuery` and
  `SqliteQueryPlanStep` for SQLite execution-plan inspection.
* Added `migration explain --db <path> --sql <SELECT> [--bind value]` with an
  explicit review warning for scans, indexes and joins.

## [2.6.1] — 2026-11-22

### Documentation

* Updated the SQLite README and release metadata to the 2.6.1 package line.

## [2.6.0] — 2026-11-22

### Added

* Added validated parameterized `SqliteQuery.select` and
  `SqliteQuery.execute` contracts with provider helpers. Multiple statements
  and mismatched SELECT/command kinds are rejected before execution.
* Added `SqliteCompanion` for parameterized partial INSERT/UPDATE statements.
* Added `SqliteReadQueue` for deterministic read ordering on a SQLite
  connection.
* Added `SqliteReadPool` for optional round-robin reads across independent
  caller-owned SQLite providers; the default single-connection queue remains
  unchanged.

## [2.1.0]

### Added

* SQLite diagnostics with SQL operation classification, bind counts/types,
  row counts, null-value coverage and captured database errors.
* NDJSON diagnostics output for `status`, `run` and `rollback` through
  `--diagnostics-file`.
* `--migrations <dart_file>` support for loading application
  `List<MigrationBase> migrations` in a temporary project worker. `run` and
  `rollback` now execute real transactional migration code. Without this
  option, `run --target` reports the current state and explains how to load
  the application's migration classes; it never pretends to apply a
  migration.

### Validation

* Added SQLite integration coverage for table rebuilds, data preservation,
  transactional rollback and CLI `run`/`status`/`rollback` smoke flows.
* Added a deterministic sync throughput benchmark with idempotent retries.

The CLI remains a separate process from an attached Flutter VM Service. Import
the generated NDJSON into the d_rocket DevTools extension when inspection in
the same timeline is needed.

## [2.0.0] — 2026-06-17

Initial release. The SQLite engine is split out of
`d_rocket` core so consumers who only need
serialization, REST, or in-memory LINQ do not pay
for the `libsqlite3` native binding.

* **New package.** `d_rocket_engine_sqlite` is the
  SQLite implementation of d_rocket's `DbEngine`
  contract. Register it once at app startup with
  `dRocketSqlite()` and the
  `Db` / `DbContext` / `DbSet` / SQL `Queryable` /
  auto-migrations stack lights up.

* **Moved code from `d_rocket` core.** The
  `SqliteEngine`, `SqliteQueryProvider`, `Db`
  facade, encryption helpers, SQLCipher probe,
  SQL LINQ translator, and `Queryable<T>` SQL
  implementation all live here now. The
  `d_rocket` core package is engine-agnostic.

* **Required companion to d_rocket 2.0.** Any
  project that uses `Db` / `DbContext` / `DbSet` /
  `@Table` in d_rocket 2.0 must add
  `d_rocket_engine_sqlite` to its `pubspec.yaml`
  and call `dRocketSqlite.register()` before
  `Db.open` / `Db.inMemory`. Without it, the ORM
  throws a clear "no engine registered" error.
