/// One row returned by SQLite's `EXPLAIN QUERY PLAN` command.
class SqliteQueryPlanStep {
  const SqliteQueryPlanStep({
    required this.id,
    required this.parent,
    required this.notUsed,
    required this.detail,
  });

  factory SqliteQueryPlanStep.fromRow(Map<String, Object?> row) {
    return SqliteQueryPlanStep(
      id: (row['id'] as num?)?.toInt() ?? 0,
      parent: (row['parent'] as num?)?.toInt() ?? 0,
      notUsed: (row['notused'] as num?)?.toInt() ?? 0,
      detail: '${row['detail'] ?? ''}',
    );
  }

  final int id;
  final int parent;
  final int notUsed;
  final String detail;

  bool get usesFullTableScan => detail.startsWith('SCAN ');
  bool get usesIndex => detail.contains('USING INDEX');

  /// Stable, transport-safe representation for diagnostics and DevTools.
  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'parent': parent,
        'notUsed': notUsed,
        'detail': detail,
        'usesFullTableScan': usesFullTableScan,
        'usesIndex': usesIndex,
      };
}
