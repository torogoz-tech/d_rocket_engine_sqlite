import 'package:d_rocket_engine_sqlite/d_rocket_engine_sqlite.dart';
import 'package:test/test.dart';

void main() {
  test('inspectSchema returns tables, indexes, foreign keys and objects', () {
    final SqliteQueryProvider provider = SqliteQueryProvider.inMemory();
    addTearDown(provider.dispose);
    provider.execute('''
      CREATE TABLE parent (id INTEGER PRIMARY KEY, name TEXT NOT NULL);
      CREATE TABLE child (
        id INTEGER PRIMARY KEY,
        parent_id INTEGER,
        CONSTRAINT fk_parent FOREIGN KEY(parent_id) REFERENCES parent(id)
      );
      CREATE INDEX child_parent_idx ON child(parent_id);
      CREATE VIEW child_view AS SELECT id FROM child;
      CREATE TRIGGER child_insert AFTER INSERT ON child BEGIN
        SELECT NEW.id;
      END;
    ''');

    final SqliteSchemaSnapshot snapshot = provider.inspectSchema();
    expect(
      snapshot.objects.map((SqliteSchemaObject object) => object.name),
      containsAll(<String>[
        'parent',
        'child',
        'child_parent_idx',
        'child_view',
        'child_insert'
      ]),
    );
    final SqliteTableInfo child = snapshot.tables
        .singleWhere((SqliteTableInfo table) => table.name == 'child');
    expect(child.columns.map((SqliteColumnInfo column) => column.name),
        <String>['id', 'parent_id']);
    expect(child.indexes.single.columns, <String>['parent_id']);
    expect(child.foreignKeys.single.table, 'parent');
    expect(child.foreignKeys.single.fromColumn, 'parent_id');
  });

  test('executeBatch commits all command statements atomically', () {
    final SqliteQueryProvider provider = SqliteQueryProvider.inMemory();
    addTearDown(provider.dispose);
    provider.execute('CREATE TABLE values_table (value INTEGER)');

    provider.executeBatch(<SqliteQuery>[
      SqliteQuery.execute(
        'INSERT INTO values_table(value) VALUES (?)',
        binds: <Object?>[1],
      ),
      SqliteQuery.execute(
        'INSERT INTO values_table(value) VALUES (?)',
        binds: <Object?>[2],
      ),
    ]);

    expect(provider.select('SELECT value FROM values_table'), hasLength(2));
  });

  test('executeBatch rolls back earlier statements after a failure', () {
    final SqliteQueryProvider provider = SqliteQueryProvider.inMemory();
    addTearDown(provider.dispose);
    provider.execute('CREATE TABLE values_table (value INTEGER UNIQUE)');

    expect(
      () => provider.executeBatch(<SqliteQuery>[
        SqliteQuery.execute(
          'INSERT INTO values_table(value) VALUES (?)',
          binds: <Object?>[1],
        ),
        SqliteQuery.execute(
          'INSERT INTO values_table(value) VALUES (?)',
          binds: <Object?>[1],
        ),
      ]),
      throwsA(isNotNull),
    );
    expect(provider.select('SELECT value FROM values_table'), isEmpty);
  });
}
