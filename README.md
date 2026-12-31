# d_rocket_engine_sqlite

<p align="center">
  <img src="assets/banner.png" alt="d_rocket_engine_sqlite banner" width="100%">
</p>

> **The SQLite engine for [d_rocket](https://pub.dev/packages/d_rocket) 3.0.0.**
> Register once at app startup; the `Db` / `DbContext` /
> `DbSet` / LINQ-SQL `Queryable` / auto-migrations
> stack lights up. If you only need serialization,
> REST, or LINQ-over-collections, you do not need
> this package — `d_rocket` stays light.

## What this package is

`d_rocket` is a single framework for the data layer
of a Dart/Flutter app. The core package (`d_rocket`)
ships the ten layers (serialization, REST, LINQ,
ORM, sync, realtime, forms, Trust/Security/Operations,
Data Contracts and State/Presentation), but the ORM layer needs a
database engine to talk to. Before 2.0 the SQLite
engine was bundled inside `d_rocket`, which meant
**every** consumer of `d_rocket` paid for the
`libsqlite3` native lib (~500KB-1MB on
Android/iOS/desktop) — even users who only wanted
`@Serializable` and `@RestClient`.

As of 2.0, the SQLite engine is its own package.
Consumers opt in:

```yaml
# pubspec.yaml
dependencies:
  d_rocket: ^3.0.0

  # Only add this if you use Db / DbContext / DbSet /
  # auto-migrations. Without it (or another
  # d_rocket_engine_* engine), Db.open throws a
  # clear "no engine registered" error.
  d_rocket_engine_sqlite: ^3.0.0
```

```dart
// main.dart
import 'package:d_rocket_engine_sqlite/d_rocket_engine_sqlite.dart';

void main() async {
  // Required: register the SQLite engine once.
  dRocketSqlite();
  initializeD();
  final db = await Db.open(path: 'app.db', ...);
}
```

## What it does

- Owns the `libsqlite3` native binding (via
  `package:sqlite3`).
- Implements d_rocket's `DbEngine` interface with
  the SQLite engine (`SqliteEngine`).
- Provides `dRocketSqlite()` (the public
  API) which wires the engine into d_rocket's
  `EngineRegistry`.
- Owns `SqliteQueryProvider` (the SQLite
  `AsyncQueryProvider` implementation).
- Owns the `Db` user-facing facade (the
  `Db.open(path: ...)` / `Db.inMemory()` entry
  point).
- Owns the SQL LINQ translator + the
  `Queryable<T>` SQL implementation, plus
  `DbSetLinqExtension` (`db.set<T>().where(...)`).
- Owns the `EncryptionConfig` / `EncryptionStatus`
  / `KeyProvider` / SQLCipher PRAGMA-redaction
  helpers.
- Owns the SQLCipher probe (auto-detects whether
  the underlying engine supports `PRAGMA key`).
- Exposes the four SQLCipher tunables through
  `EncryptionConfig` (kdf iterations, HMAC size,
  page size, kdf algorithm).
- Provides `SqliteValueConverter<T>` registrations for custom values such as
  decimals and dates used by `SqliteCompanion` binds.
- Provides `SqliteMigrationReview` so destructive schema changes are reported
  for explicit review instead of being treated like safe additions.

## Native binding strategy

> **Important: this engine uses `package:sqlite3` for its native SQLite
> transport.** This remains the supported 3.0.0 implementation; d_rocket does
> not claim to ship a replacement native binding in this release.

**What this means for you today:**

* You get a working SQLite engine on iOS, Android,
  macOS, Windows, and Linux.
* The native lib (`libsqlite3` / SQLCipher) is
  loaded via `package:sqlite3`.
* The public engine API is stable for the 3.0.0
  contract; native binding changes require a
  separately documented compatibility decision.

## What's not in this package

- **The ORM itself.** `DbContext`, `DbSet<T>`,
  `@Table`, `MigrationBase`, `EntityMeta`, the
  auto-migrator — all of that lives in `d_rocket`.
  The engine just executes SQL and provides the
  LINQ SQL translator.
- **The other layers.** Serialization, REST, sync,
  realtime. They live in `d_rocket` and don't
  need the engine.
- **Web support.** The `sqlite3` package is a
  `dart:ffi` binding; it does not compile to JS
  / WASM. Web support requires a different engine
  (`d_rocket_engine_web` for IndexedDB browser support).

## How it works

```
your app
  ↓ Db.open(path: 'app.db', ...)
  d_rocket_engine_sqlite (3.0.0)
  ↓ Db()  →  d_rocket EngineRegistry.findOrThrow() → SqliteEngine
  ↓ SqliteQueryProvider.file(path, password: ..., config: ...)
  ↓ LINQ: Queryable<T> + translator.dart (SQL → SQL fragments)
package:sqlite3 (3.x)
  ↓ libsqlite3 native
SQLite (on disk, encrypted with SQLCipher if password)
```

The engine is the only piece that talks to the
native lib. Every other layer talks to the engine
through `AsyncQueryProvider` (the d_rocket
abstraction) and `DbEngine` (the engine registry
contract). If you want a Postgres or web
engine, you can write one that implements
`DbEngine` + `AsyncQueryProvider` + a
`Queryable<T>` for the dialect, register it via
`EngineRegistry.register(...)`, and `d_rocket`
doesn't change.

## Encryption

`d_rocket_engine_sqlite` supports SQLCipher out of
the box (when the underlying native lib is
SQLCipher — the consumer is responsible for
bundling `sqlcipher_flutter_libs` on Flutter or
`libsqlcipher` on desktop):

```dart
final db = await Db.open(
  path: 'app.db',
  password: 'master-password',
  encryptionConfig: EncryptionConfig(
    kdfIterations: 256000,
    hmacUse: true,
    pageSize: 4096,
    kdfAlgorithm: 'PBKDF2_HMAC_SHA512',
  ),
);
```

If you pass a `password` and the underlying engine
is plain SQLite (not SQLCipher), `Db.open` throws
a `DatabaseException` at open time with a clear
message ("the underlying engine is not SQLCipher").

## Query-plan review

SQLite query plans are available without interpolating bind values:

```dart
final plan = provider.explainQuery(
  SqliteQuery.select(
    'SELECT name FROM users WHERE id = ?',
    binds: <Object?>[7],
  ),
);
```

For command-line review, use:

```bash
dart run d_rocket_engine_sqlite:migration explain \
  --db app.db \
  --sql "SELECT name FROM users WHERE id = ?" \
  --bind 7
```

The command is advisory. Review full scans, missing indexes and unexpectedly
large joins before shipping; it never rewrites SQL or applies migrations.

## Schema inspection and advanced SQLite

`SqliteQueryProvider.inspectSchema()` returns catalog objects plus typed table,
column, index and foreign-key metadata. `executeBatch()` runs command queries
inside one transaction and rolls back the complete batch when a command fails.
Advanced SQLite features remain explicit typed SQL rather than being silently
pretended as portable LINQ: CTEs, window functions, views, triggers and FTS5
are supported through `SqliteQuery.select` / `SqliteQuery.execute`.

When an advanced query should return a domain projection, use the typed
mapping boundary instead of passing raw rows through the application:

```dart
final List<AccountTotal> totals = provider.selectMapped<AccountTotal>(
  SqliteQuery.select(
    'SELECT account_id, SUM(amount) AS total FROM ledger GROUP BY account_id',
  ),
  (Row row) => AccountTotal(
    accountId: row['account_id']! as String,
    total: row['total']! as int,
  ),
);
```

`selectMappedAsync` provides the same contract for async callers. The SQL
remains parameterized and SQLite-specific; the mapper is the explicit,
type-safe boundary back into the application model.

`Db.pendingSyncChanges()` rehydrates the durable mutation queue after a process
restart. Applications that intentionally discard user-scoped offline work can
call `Db.clearPendingSyncChanges()` from their logout policy. When the database
is opened with `identity: identitySessionManager`, the SQLite facade registers
that cleanup automatically and clears pending user-scoped mutations during
logout. The registration is removed when `Db.close()` is called. Without
`identity`, d_rocket does not silently delete queued mutations on an identity
change.

```dart
final db = await Db.open(
  path: 'app.db',
  identity: identitySessionManager,
);
```

## Status (2026-12-09)

| | |
|---|---|
| Current release line | 3.0.0 (paired with d_rocket 3.0.0) |
| pana | (scored by pub.dev on first publish) |
| Tests | 303 passing, 1 skip when no SQLCipher |
| Lockstep | follows d_rocket 3.0.0 |

## License

MIT. See [LICENSE](https://github.com/torogoz-tech/d_rocket_engine_sqlite/blob/main/LICENSE).

## Author

**Abner Velasco** — *Arquitecto de Soluciones*

[![LinkedIn](https://img.shields.io/badge/LinkedIn-Abner%20Velasco-0A66C2?style=for-the-badge&logo=linkedin&logoColor=white)](https://www.linkedin.com/in/abnervelasco/)
