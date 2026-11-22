import 'package:d_rocket/d_rocket.dart';
import 'package:d_rocket_engine_sqlite/d_rocket_engine_sqlite.dart';
import 'package:test/test.dart';

void main() {
  test('flags unsafe schema operations for CLI review', () {
    final SqliteMigrationReview review = SqliteMigrationReview.fromDiffs(
      <SchemaDiff>[
        const SchemaDiff(
          severity: DiffSeverity.safe,
          type: SchemaOperationType.addColumn,
          tableName: 'users',
          sql: 'ALTER TABLE users ADD COLUMN name TEXT',
          reason: 'nullable column',
        ),
        const SchemaDiff(
          severity: DiffSeverity.unsafe,
          type: SchemaOperationType.dropColumn,
          tableName: 'users',
          sql: 'ALTER TABLE users DROP COLUMN legacy',
          reason: 'data loss requires a hand-written migration',
        ),
      ],
    );

    expect(review.requiresAttention, isTrue);
    expect(review.unsafe, hasLength(1));
    expect(review.messages.last, contains('Review required'));
    expect(review.messages.join('\n'), contains('dropColumn'));
  });
}
