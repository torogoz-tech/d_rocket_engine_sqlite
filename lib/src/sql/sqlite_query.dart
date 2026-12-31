/// A validated parameterized custom SQLite statement.
class SqliteQuery {
  SqliteQuery._({
    required this.sql,
    required List<Object?> binds,
    required this.expectsRows,
  }) : binds = List<Object?>.unmodifiable(binds) {
    _validate(sql, expectsRows);
  }

  factory SqliteQuery.select(String sql,
      {List<Object?> binds = const <Object?>[]}) {
    return SqliteQuery._(sql: sql, binds: binds, expectsRows: true);
  }

  factory SqliteQuery.execute(String sql,
      {List<Object?> binds = const <Object?>[]}) {
    return SqliteQuery._(sql: sql, binds: binds, expectsRows: false);
  }

  final String sql;
  final List<Object?> binds;
  final bool expectsRows;

  static void _validate(String sql, bool expectsRows) {
    final String normalized = sql.trimLeft();
    if (normalized.isEmpty || normalized.contains('\u0000')) {
      throw ArgumentError.value(
          sql, 'sql', 'SQL cannot be empty or contain NUL');
    }
    final String withoutTerminator = normalized.endsWith(';')
        ? normalized.substring(0, normalized.length - 1).trimRight()
        : normalized;
    if (withoutTerminator.contains(';')) {
      throw ArgumentError.value(
        sql,
        'sql',
        'Multiple SQL statements are not allowed in one SqliteQuery',
      );
    }
    final String keyword = normalized.split(RegExp(r'\s+')).first.toUpperCase();
    final bool isSelect =
        keyword == 'SELECT' || keyword == 'WITH' || keyword == 'PRAGMA';
    if (expectsRows != isSelect) {
      throw ArgumentError.value(
        sql,
        'sql',
        expectsRows
            ? 'Expected a SELECT-like statement'
            : 'Expected a command statement',
      );
    }
  }
}
