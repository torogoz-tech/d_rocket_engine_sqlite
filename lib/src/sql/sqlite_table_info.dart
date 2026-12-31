import 'sqlite_column_info.dart';
import 'sqlite_foreign_key_info.dart';
import 'sqlite_index_info.dart';

/// Complete inspection metadata for one SQLite table.
class SqliteTableInfo {
  /// Creates table metadata.
  const SqliteTableInfo({
    required this.name,
    required this.columns,
    required this.indexes,
    required this.foreignKeys,
  });

  /// Table name.
  final String name;

  /// Columns in declaration order.
  final List<SqliteColumnInfo> columns;

  /// Indexes belonging to this table.
  final List<SqliteIndexInfo> indexes;

  /// Foreign-key mappings declared by this table.
  final List<SqliteForeignKeyInfo> foreignKeys;
}
