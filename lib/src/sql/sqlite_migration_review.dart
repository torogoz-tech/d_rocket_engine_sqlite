import 'package:d_rocket/d_rocket.dart';

/// Review summary for schema changes that need an explicit SQLite migration.
class SqliteMigrationReview {
  /// Builds a review from the pending schema diff.
  factory SqliteMigrationReview.fromDiffs(List<SchemaDiff> diffs) {
    return SqliteMigrationReview._(
      diffs: diffs,
      unsafe: diffs
          .where((SchemaDiff diff) => diff.severity == DiffSeverity.unsafe)
          .toList(),
    );
  }

  const SqliteMigrationReview._({
    required this.diffs,
    required this.unsafe,
  });

  /// Every detected change, including safe additions.
  final List<SchemaDiff> diffs;

  /// Changes that must not be applied automatically.
  final List<SchemaDiff> unsafe;

  /// Whether a human must review the migration before execution.
  bool get requiresAttention => unsafe.isNotEmpty;

  /// A stable CLI-friendly summary with explicit destructive guidance.
  List<String> get messages {
    final List<String> result = <String>[];
    for (final SchemaDiff diff in diffs) {
      if (diff.severity == DiffSeverity.safe) {
        result.add('SAFE ${diff.type.name}: ${diff.tableName}');
      } else {
        result.add(
          'REVIEW ${diff.type.name}: ${diff.tableName} — ${diff.reason}',
        );
      }
    }
    if (requiresAttention) {
      result.add(
        'Review required: do not apply DROP, type changes, or other '
        'destructive ALTER TABLE operations automatically.',
      );
    }
    return result;
  }
}
