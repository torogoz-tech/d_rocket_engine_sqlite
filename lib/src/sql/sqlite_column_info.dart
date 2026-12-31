/// Metadata for one SQLite table column.
class SqliteColumnInfo {
  /// Creates column metadata.
  const SqliteColumnInfo({
    required this.name,
    required this.type,
    required this.notNull,
    required this.primaryKeyPosition,
    this.defaultValue,
  });

  /// Column name.
  final String name;

  /// Declared SQLite type.
  final String type;

  /// Whether the column has a NOT NULL constraint.
  final bool notNull;

  /// One-based primary-key position, or zero when not part of the key.
  final int primaryKeyPosition;

  /// Declared default expression, if present.
  final Object? defaultValue;
}
