# Changelog

All notable changes to `d_rocket_engine_sqlite` are
documented in this file. Versions follow
[Semantic Versioning](https://semver.org/) and
**lockstep with `d_rocket`** — every
`d_rocket` release ships a paired
`d_rocket_engine_sqlite` release with the same
version number.

## [Unreleased]

Future changes will be listed here.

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

## [2.1.0] — Unreleased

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
