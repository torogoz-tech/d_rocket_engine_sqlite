/// Metadata for one SQLite foreign-key column mapping.
class SqliteForeignKeyInfo {
  /// Creates foreign-key metadata.
  const SqliteForeignKeyInfo({
    required this.table,
    required this.fromColumn,
    required this.toColumn,
    required this.onUpdate,
    required this.onDelete,
  });

  /// Referenced table.
  final String table;

  /// Local column.
  final String fromColumn;

  /// Referenced column.
  final String toColumn;

  /// ON UPDATE action.
  final String onUpdate;

  /// ON DELETE action.
  final String onDelete;
}
