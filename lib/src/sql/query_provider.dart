/// The SQLite query provider.
///
/// Owns a `sqlite3.Database` and exposes the operations the
/// queryable needs.
///
///: this class now implements [AsyncQueryProvider]
/// (the async-first storage backend contract). The underlying
/// sqlite3 binding is still synchronous — the `*Async` methods
/// just wrap the sync calls in `Future.value(...)`. The legacy
/// sync methods (`select`, `execute`, `dispose`, `selectWithBinds`)
/// are kept so that existing tests and code can continue to call
/// them without `await` ( will deprecate them in favour
/// of the `*Async` versions).
library;

import 'package:d_rocket/d_rocket.dart';
import 'package:sqlite3/sqlite3.dart';

import 'encryption_config.dart';
import 'sqlite_query.dart';
import 'sqlite_query_plan_step.dart';
import 'sqlite_column_info.dart';
import 'sqlite_foreign_key_info.dart';
import 'sqlite_index_info.dart';
import 'sqlite_schema_object.dart';
import 'sqlite_schema_snapshot.dart';
import 'sqlite_table_info.dart';

///: a generic database exception. Wraps any
/// error raised by the underlying sqlite3 binding (and
/// anything thrown by user-defined providers, in the future).
///
/// Use this for `throwsA(isA<DatabaseException>)` matchers
/// in tests, and `try { ... } on DatabaseException catch (e) { ... }`
/// in user code.
///
/// Why a wrapper? The sqlite3 package throws
/// [SqliteException] directly; the refactor moved
/// to `Map<String, Object?>`-based rows and
/// dropped the `package:sqlite3` import from the public
/// barrel. The exception was leaking out as an unhandled
/// type. Wrapping it in [DatabaseException] keeps the
/// public API self-contained.
///
/// In Phase 1, [DatabaseException] lives in
/// `lib/src/orm/database_exception.dart` (engine-
/// agnostic) so it can be exported from the
/// d_rocket barrel without dragging the sqlite3
/// types into consumer code that does not use
/// the ORM. The class is re-exported from this
/// file for backward compat with the 1.x API.

// (DatabaseException moved to orm/database_exception.dart.)

/// helper: wraps a synchronous DB call in a
/// try/catch that converts [SqliteException] (and any other
/// error) into a [DatabaseException]. The original is
/// preserved as the `cause`.
T _wrap<T>(T Function() op) {
  try {
    return op();
  } on DatabaseException {
    rethrow;
  } catch (e) {
    throw DatabaseException(e.toString(), cause: e);
  }
}

/// helper: same as [_wrap] but for `Future<T>`.
Future<T> _wrapAsync<T>(Future<T> Function() op) async {
  try {
    return await op();
  } on DatabaseException {
    rethrow;
  } catch (e) {
    throw DatabaseException(e.toString(), cause: e);
  }
}

/// Owns a `sqlite3.Database` and exposes the operations the
/// queryable needs.
///
/// In 2.0.0, this class implements both
/// [AsyncQueryProvider] (the canonical
/// engine-agnostic contract) and
/// [LegacySyncQueryProvider] (the 1.x-style
/// sync API, engine-specific to SQLite).
/// The dual implementation lets the same
/// `SqliteQueryProvider` instance back both
/// the new `toListAsync_` / `countAsync_`
/// / … API (engine-agnostic) and the legacy
/// `toList_` / `count_` / … API (SQLite
/// only).
class SqliteQueryProvider
    implements AsyncQueryProvider, LegacySyncQueryProvider {
  final Database _db;
  bool _disposed = false;

  SqliteQueryProvider._(this._db);

  /// Opens an in-memory database. Convenient for tests and for
  /// ephemeral apps.
  ///
  /// If [password] is non-null, the open call is followed by
  /// `PRAGMA key = '<password>'` and a verification query
  /// (a `SELECT count(*) FROM sqlite_master`) to surface
  /// wrong-password errors as a [DatabaseException] at open
  /// time instead of at first read. The `PRAGMA key` is a
  /// no-op on a vanilla SQLite engine — the consumer is
  /// responsible for bundling a SQLCipher build
  /// (`sqlcipher_flutter_libs` on Flutter, or `libsqlcipher`
  /// installed system-wide on desktop) when [password] is
  /// non-null. See `doc/13-faq.md` for the full setup.
  ///
  /// If [encryptionConfig] is non-null and [password] is also
  /// non-null, the four SQLCipher PRAGMAs in the config are
  /// applied before `PRAGMA key` (the order required by the
  /// supported SQLCipher builds). The config is validated first; a bad value
  /// raises [ArgumentError] before the engine is touched.
  factory SqliteQueryProvider.inMemory({
    String? password,
    EncryptionConfig? encryptionConfig,
    bool requireEncryption = false,
  }) {
    encryptionConfig?.validate();
    final Database db = sqlite3.openInMemory();
    _applyConnectionPragmas(db);
    if (password != null) {
      _applyPragmaKey(db, password, encryptionConfig);
    }
    final SqliteQueryProvider provider = SqliteQueryProvider._(db);
    if (requireEncryption && !provider.usesSqlCipher) {
      provider.dispose();
      throw DatabaseException(
        'Encryption was required, but the active SQLite engine is not SQLCipher-backed.',
      );
    }
    return provider;
  }

  /// Opens a file-backed database at [path].
  ///
  /// If [password] is non-null, the open call is followed by
  /// `PRAGMA key = '<password>'` and a verification query
  /// (a `SELECT count(*) FROM sqlite_master`) to surface
  /// wrong-password errors as a [DatabaseException] at open
  /// time instead of at first read. The `PRAGMA key` is a
  /// no-op on a vanilla SQLite engine — the consumer is
  /// responsible for bundling a SQLCipher build
  /// (`sqlcipher_flutter_libs` on Flutter, or `libsqlcipher`
  /// installed system-wide on desktop) when [password] is
  /// non-null. See `doc/13-faq.md` for the full setup.
  ///
  /// If [encryptionConfig] is non-null and [password] is also
  /// non-null, the four SQLCipher PRAGMAs in the config are
  /// applied before `PRAGMA key` (the order required by the
  /// supported SQLCipher builds). The config is validated first; a bad value
  /// raises [ArgumentError] before the engine is touched.
  factory SqliteQueryProvider.file(
    String path, {
    String? password,
    EncryptionConfig? encryptionConfig,
    bool requireEncryption = false,
  }) {
    encryptionConfig?.validate();
    final Database db = sqlite3.open(path);
    _applyConnectionPragmas(db);
    if (password != null) {
      _applyPragmaKey(db, password, encryptionConfig);
    }
    final SqliteQueryProvider provider = SqliteQueryProvider._(db);
    if (requireEncryption && !provider.usesSqlCipher) {
      provider.dispose();
      throw DatabaseException(
        'Encryption was required, but the active SQLite engine is not SQLCipher-backed.',
      );
    }
    return provider;
  }

  /// Wraps an existing `Database` instance. Use this if the caller
  /// has already opened the database (e.g. via `sqlite3.openInMemory`)
  /// and wants to keep ownership of the lifecycle.
  factory SqliteQueryProvider.fromDatabase(Database db) =>
      SqliteQueryProvider._(db);

  /// helper: runs the connection-level PRAGMAs that
  /// must be set on every open. Currently:
  ///
  /// * `PRAGMA foreign_keys = ON` — enable foreign
  ///   key constraint enforcement. SQLite ships
  ///   with FK enforcement **off** by default
  ///   (for backwards compatibility); without
  ///   this PRAGMA, `FOREIGN KEY (col) REFERENCES
  ///   table(col)` clauses in `CREATE TABLE` are
  ///   parsed and stored but never enforced. This
  ///   is a silent data-integrity risk: a row
  ///   can be inserted with a dangling reference
  ///   and the constraint violation only surfaces
  ///   if a tool happens to re-enable FKs. Setting
  ///   this PRAGMA at open time makes d_rocket
  ///   match the behaviour the user expects from
  ///   the ORM annotations.
  ///
  /// The PRAGMA is set unconditionally — it has
  /// no effect when the schema has no FK clauses,
  /// and it does not interact with the SQLCipher
  /// PRAGMAs in [EncryptionConfig].
  static void _applyConnectionPragmas(Database db) {
    db.execute('PRAGMA foreign_keys = ON');
  }

  /// helper: runs `PRAGMA key = '<escaped>'` (and, if
  /// [config] is non-null, the four `PRAGMA cipher_*`
  /// statements from the config), then verifies the
  /// key works. Throws [DatabaseException] on wrong
  /// password (the underlying engine raises
  /// `SQLITE_NOTADB` on the first read of an encrypted
  /// page when the key is wrong). Single quotes in
  /// [password] are escaped by doubling
  /// (`O'Brien` -> `O''Brien`), so user input is safe
  /// to interpolate.
  static void _applyPragmaKey(
    Database db,
    String password, [
    EncryptionConfig? config,
  ]) {
    final String escaped = password.replaceAll("'", "''");
    config?.applyTo(db);
    db.execute("PRAGMA key = '$escaped'");
    try {
      db.select('SELECT count(*) FROM sqlite_master');
    } on SqliteException catch (e) {
      db.close();
      throw DatabaseException(
        'Failed to open encrypted database: the password is '
        'incorrect, the file is not a SQLCipher database, or '
        'the underlying engine is not SQLCipher. '
        'See doc/13-faq.md for the SQLCipher setup. '
        'Underlying error: ${e.toString()}',
        cause: e,
      );
    }
  }

  /// The underlying `Database`. Exposed for callers that need to
  /// run ad-hoc SQL.
  Database get database => _db;

  // ─── Legacy sync API (kept for backward compatibility) ─────

  /// Legacy sync API (pre-). Use [selectAsync] in
  /// new code.
  List<Row> select(String sql) {
    final DateTime started = DateTime.now();
    try {
      final List<Row> rows = _wrap(() => _db.select(sql));
      _recordDatabaseEvent(
        operation: _sqlOperation(sql),
        sql: sql,
        started: started,
        rowCount: rows.length,
      );
      return rows;
    } catch (error) {
      _recordDatabaseEvent(
        operation: _sqlOperation(sql),
        sql: sql,
        started: started,
        error: error,
      );
      rethrow;
    }
  }

  /// Executes a validated custom SELECT with bound parameters.
  List<Row> selectQuery(SqliteQuery query) {
    if (!query.expectsRows) {
      throw ArgumentError.value(query, 'query', 'Expected a SELECT query');
    }
    return selectWithBinds(query.sql, query.binds);
  }

  /// Executes a validated SELECT and maps every row to [T].
  ///
  /// This is the typed boundary for SQLite features outside the LINQ
  /// translator, such as CTEs, window functions, FTS, views and triggers.
  /// SQL remains parameterized in [SqliteQuery], while application code
  /// receives a domain projection instead of carrying raw row maps onward.
  List<T> selectMapped<T>(
    SqliteQuery query,
    T Function(Row row) mapper,
  ) {
    return selectQuery(query).map(mapper).toList(growable: false);
  }

  /// Returns SQLite's execution plan for a validated SELECT query.
  ///
  /// This is intentionally exposed by the SQLite provider rather than the
  /// engine-agnostic LINQ API: query-plan terminology and `EXPLAIN QUERY
  /// PLAN` are SQLite-specific. Bind parameters are preserved and never
  /// interpolated into the SQL string.
  List<SqliteQueryPlanStep> explainQuery(SqliteQuery query) {
    if (!query.expectsRows) {
      throw ArgumentError.value(query, 'query', 'Expected a SELECT query');
    }
    final String sql = query.sql.trimRight().endsWith(';')
        ? query.sql.trimRight().substring(0, query.sql.trimRight().length - 1)
        : query.sql;
    final List<Row> rows = selectWithBinds(
      'EXPLAIN QUERY PLAN $sql',
      query.binds,
    );
    return rows
        .map((Row row) => SqliteQueryPlanStep.fromRow(row))
        .toList(growable: false);
  }

  /// Executes validated statements atomically in one transaction.
  ///
  /// If any statement fails, all preceding statements are rolled back and the
  /// original error is rethrown. Each query must be a command query; SELECTs
  /// belong in [selectQuery].
  void executeBatch(Iterable<SqliteQuery> queries) {
    final List<SqliteQuery> batch = List<SqliteQuery>.of(queries);
    if (batch.any((SqliteQuery query) => query.expectsRows)) {
      throw ArgumentError.value(
        queries,
        'queries',
        'executeBatch accepts command queries only',
      );
    }
    if (batch.isEmpty) return;
    execute('BEGIN');
    try {
      for (final SqliteQuery query in batch) {
        executeQuery(query);
      }
      execute('COMMIT');
    } on Object {
      try {
        execute('ROLLBACK');
      } on Object {
        // Preserve the original batch failure.
      }
      rethrow;
    }
  }

  /// Returns tables, columns, indexes, foreign keys, views and triggers.
  SqliteSchemaSnapshot inspectSchema() {
    final List<Row> objectRows = selectWithBinds(
      'SELECT type, name, sql FROM sqlite_master '
      "WHERE name NOT LIKE 'sqlite_%' ORDER BY type, name",
      const <Object?>[],
    );
    final List<SqliteSchemaObject> objects = objectRows
        .map((Row row) => SqliteSchemaObject(
              name: row['name']! as String,
              type: row['type']! as String,
              sql: row['sql'] as String?,
            ))
        .toList(growable: false);
    final List<SqliteTableInfo> tables = objects
        .where((SqliteSchemaObject object) => object.type == 'table')
        .map((SqliteSchemaObject object) => _inspectTable(object.name))
        .toList(growable: false);
    return SqliteSchemaSnapshot(objects: objects, tables: tables);
  }

  SqliteTableInfo _inspectTable(String table) {
    final String identifier = _quoteIdentifier(table);
    final List<Row> columnRows = select('PRAGMA table_info($identifier)');
    final List<SqliteColumnInfo> columns = columnRows
        .map((Row row) => SqliteColumnInfo(
              name: row['name']! as String,
              type: row['type'] as String? ?? '',
              notNull: (row['notnull']! as int) != 0,
              primaryKeyPosition: row['pk']! as int,
              defaultValue: row['dflt_value'],
            ))
        .toList(growable: false);
    final List<Row> indexRows = select('PRAGMA index_list($identifier)');
    final List<SqliteIndexInfo> indexes = indexRows.map((Row row) {
      final String indexName = row['name']! as String;
      final List<Row> indexColumns = select(
        'PRAGMA index_info(${_quoteIdentifier(indexName)})',
      );
      return SqliteIndexInfo(
        name: indexName,
        unique: (row['unique']! as int) != 0,
        origin: row['origin'] as String? ?? '',
        columns: indexColumns
            .map((Row column) => column['name']! as String)
            .toList(growable: false),
      );
    }).toList(growable: false);
    final List<Row> foreignKeyRows =
        select('PRAGMA foreign_key_list($identifier)');
    final List<SqliteForeignKeyInfo> foreignKeys = foreignKeyRows
        .map((Row row) => SqliteForeignKeyInfo(
              table: row['table']! as String,
              fromColumn: row['from']! as String,
              toColumn: row['to'] as String? ?? '',
              onUpdate: row['on_update']! as String,
              onDelete: row['on_delete']! as String,
            ))
        .toList(growable: false);
    return SqliteTableInfo(
      name: table,
      columns: columns,
      indexes: indexes,
      foreignKeys: foreignKeys,
    );
  }

  String _quoteIdentifier(String value) {
    if (value.isEmpty || value.contains('\u0000')) {
      throw ArgumentError.value(
          value, 'identifier', 'Invalid SQLite identifier');
    }
    return '"${value.replaceAll('"', '""')}"';
  }

  /// Legacy sync API (pre-). Use [selectAsync] in
  /// new code.
  @override
  List<Row> selectWithBinds(String sql, List<Object?> binds) {
    final DateTime started = DateTime.now();
    try {
      final List<Row> rows = _wrap(() {
        if (binds.isEmpty) return _db.select(sql);
        final stmt = _db.prepare(sql);
        try {
          return stmt.select(binds);
        } finally {
          stmt.close();
        }
      });
      _recordDatabaseEvent(
        operation: _sqlOperation(sql),
        sql: sql,
        binds: binds,
        started: started,
        rowCount: rows.length,
      );
      return rows;
    } catch (error) {
      _recordDatabaseEvent(
        operation: 'select',
        sql: sql,
        binds: binds,
        started: started,
        error: error,
      );
      rethrow;
    }
  }

  /// Legacy sync API (pre-). Use [executeAsync] in
  /// new code.
  void execute(String sql, [List<Object?>? binds]) {
    final DateTime started = DateTime.now();
    try {
      _wrap(() {
        if (binds == null || binds.isEmpty) {
          _db.execute(sql);
          return;
        }
        final stmt = _db.prepare(sql);
        try {
          stmt.execute(binds);
        } finally {
          stmt.close();
        }
      });
      _recordDatabaseEvent(
        operation: _sqlOperation(sql),
        sql: sql,
        binds: binds,
        started: started,
      );
    } catch (error) {
      _recordDatabaseEvent(
        operation: _sqlOperation(sql),
        sql: sql,
        binds: binds,
        started: started,
        error: error,
      );
      rethrow;
    }
  }

  /// Executes a validated custom command with bound parameters.
  void executeQuery(SqliteQuery query) {
    if (query.expectsRows) {
      throw ArgumentError.value(query, 'query', 'Expected a command query');
    }
    execute(query.sql, query.binds);
  }

  /// Legacy sync API (pre-). Use [disposeAsync] in
  /// new code.
  void dispose() => _db.close();

  // ─── async API (implements [AsyncQueryProvider]) ──

  @override
  Future<List<Object?>> selectAsync(String sql, [List<Object?>? binds]) {
    return _wrapAsync(() async {
      if (binds == null || binds.isEmpty) {
        return select(sql);
      }
      return selectWithBinds(sql, binds);
    });
  }

  /// Async counterpart of [selectMapped].
  Future<List<T>> selectMappedAsync<T>(
    SqliteQuery query,
    T Function(Row row) mapper,
  ) async {
    if (!query.expectsRows) {
      throw ArgumentError.value(query, 'query', 'Expected a SELECT query');
    }
    final List<Object?> rows = await selectAsync(query.sql, query.binds);
    return rows.cast<Row>().map(mapper).toList(growable: false);
  }

  @override
  Future<void> executeAsync(String sql, [List<Object?>? binds]) {
    return _wrapAsync(() async {
      execute(sql, binds);
    });
  }

  @override
  Future<int?> executeAndReturnAffectedAsync(String sql,
      [List<Object?>? binds]) {
    return _wrapAsync(() async {
      execute(sql, binds);
      final List<Row> rows = _db.select('SELECT changes() AS changes');
      return rows.isEmpty ? null : rows.first['changes'] as int;
    });
  }

  /// Whether this live connection exposes SQLCipher metadata.
  bool get usesSqlCipher => _db.select('PRAGMA cipher_version').isNotEmpty;

  @override
  Future<int> lastInsertRowIdAsync() async => _wrap(() => _db.lastInsertRowId);

  @override
  Future<void> beginTransactionAsync() async {
    execute('BEGIN');
  }

  @override
  Future<void> commitAsync() async {
    execute('COMMIT');
  }

  @override
  Future<void> rollbackAsync() async {
    // SQLite may already have aborted the transaction on SQLITE_FULL.
    if (!_db.autocommit) execute('ROLLBACK');
  }

  @override
  Future<void> disposeAsync() async {
    _disposed = true;
    _db.close();
  }

  /// Whether the underlying engine connection is
  /// still alive. Returns `false` after [disposeAsync]
  /// has been called. Useful for `Db.isOpen` and
  /// the diagnostics snapshot.
  @override
  bool get isOpen => !_disposed;
}

void _recordDatabaseEvent({
  required String operation,
  required String sql,
  required DateTime started,
  List<Object?>? binds,
  int? rowCount,
  Object? error,
}) {
  final diagnostics = DrocketDiagnostics.instance;
  diagnostics.record(
    DiagnosticEvent(
      category: diagnostics.isLinqContext
          ? DiagnosticCategory.linq
          : DiagnosticCategory.database,
      operation: operation,
      startedAt: started,
      duration: DateTime.now().difference(started),
      success: error == null,
      error: error == null ? null : redactPragmaKey(error.toString()),
      metadata: <String, Object?>{
        'sql': redactPragmaKey(sql),
        'sqlKind': _sqlOperation(sql),
        if (binds != null) 'bindCount': binds.length,
        if (binds != null)
          'bindTypes': <String>[
            for (final Object? bind in binds) _bindType(bind),
          ],
        if (diagnostics.includeSensitiveData && binds != null) 'binds': binds,
        if (rowCount != null) 'rowCount': rowCount,
      },
    ),
  );
}

String _sqlOperation(String sql) {
  final String normalized = sql.trimLeft().toUpperCase();
  if (normalized.startsWith('SELECT') || normalized.startsWith('WITH')) {
    return 'select';
  }
  if (normalized.startsWith('INSERT')) return 'insert';
  if (normalized.startsWith('UPDATE')) return 'update';
  if (normalized.startsWith('DELETE')) return 'delete';
  if (normalized.startsWith('CREATE') ||
      normalized.startsWith('ALTER') ||
      normalized.startsWith('DROP') ||
      normalized.startsWith('RENAME') ||
      normalized.startsWith('VACUUM') ||
      normalized.startsWith('PRAGMA')) {
    return 'ddl';
  }
  return 'execute';
}

String _bindType(Object? value) {
  if (value == null) return 'null';
  if (value is String) return 'string';
  if (value is int) return 'int';
  if (value is double) return 'double';
  if (value is num) return 'number';
  if (value is bool) return 'bool';
  if (value is List<int>) return 'blob';
  return value.runtimeType.toString();
}
