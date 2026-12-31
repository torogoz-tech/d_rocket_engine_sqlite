/// A schema object discovered in SQLite's catalog.
class SqliteSchemaObject {
  /// Creates a schema object description.
  const SqliteSchemaObject({
    required this.name,
    required this.type,
    this.sql,
  });

  /// The catalog name.
  final String name;

  /// `table`, `index`, `view` or `trigger`.
  final String type;

  /// The original CREATE statement, when SQLite stores one.
  final String? sql;
}
