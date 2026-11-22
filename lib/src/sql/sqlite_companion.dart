import 'sqlite_query.dart';
import 'sqlite_value_converters.dart';

/// Builds parameterized partial INSERT and UPDATE statements for SQLite.
class SqliteCompanion {
  const SqliteCompanion({
    required this.table,
    required this.values,
    this.converters,
  });

  final String table;
  final Map<String, Object?> values;
  final SqliteValueConverters? converters;

  SqliteQuery insertQuery() {
    _validateValues();
    final List<String> columns = values.keys.toList();
    return SqliteQuery.execute(
      'INSERT INTO ${_identifier(table)} '
      '(${columns.map(_identifier).join(', ')}) '
      'VALUES (${List<String>.filled(columns.length, '?').join(', ')})',
      binds: columns.map((String column) => _encode(values[column])).toList(),
    );
  }

  SqliteQuery updateQuery({required Map<String, Object?> where}) {
    _validateValues();
    if (where.isEmpty) {
      throw ArgumentError.value(where, 'where', 'Update criteria is required.');
    }
    final List<String> columns = values.keys.toList();
    final List<String> predicates = where.keys
        .map((String column) => '${_identifier(column)} = ?')
        .toList();
    return SqliteQuery.execute(
      'UPDATE ${_identifier(table)} SET '
      '${columns.map((String column) => '${_identifier(column)} = ?').join(', ')} '
      'WHERE ${predicates.join(' AND ')}',
      binds: <Object?>[
        ...columns.map((String column) => _encode(values[column])),
        ...where.values.map(_encode),
      ],
    );
  }

  Object? _encode(Object? value) => converters?.encode(value) ?? value;

  void _validateValues() {
    if (values.isEmpty) {
      throw ArgumentError.value(
          values, 'values', 'At least one value is required.');
    }
  }
}

String _identifier(String value) {
  if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(value)) {
    throw ArgumentError.value(
        value, 'identifier', 'Invalid SQLite identifier.');
  }
  return '"$value"';
}
