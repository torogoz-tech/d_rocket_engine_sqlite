import 'sqlite_schema_object.dart';
import 'sqlite_table_info.dart';

/// Read-only database schema inspection result.
class SqliteSchemaSnapshot {
  /// Creates a schema snapshot.
  const SqliteSchemaSnapshot({
    required this.objects,
    required this.tables,
  });

  /// All catalog objects, including views and triggers.
  final List<SqliteSchemaObject> objects;

  /// Detailed table metadata keyed by table name.
  final List<SqliteTableInfo> tables;
}
