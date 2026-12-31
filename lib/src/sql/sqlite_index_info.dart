/// Metadata for one SQLite index.
class SqliteIndexInfo {
  /// Creates index metadata.
  const SqliteIndexInfo({
    required this.name,
    required this.unique,
    required this.origin,
    required this.columns,
  });

  /// Index name.
  final String name;

  /// Whether duplicate indexed values are rejected.
  final bool unique;

  /// SQLite origin code, such as `c`, `u` or `pk`.
  final String origin;

  /// Indexed columns in order.
  final List<String> columns;
}
