import 'package:d_rocket_engine_sqlite/d_rocket_engine_sqlite.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  test('builds parameterized partial insert and update queries', () {
    const SqliteCompanion companion = SqliteCompanion(
      table: 'accounts',
      values: <String, Object?>{'name': 'Ada', 'balance': 10},
    );
    final SqliteQuery insert = companion.insertQuery();
    final SqliteQuery update = companion.updateQuery(
      where: <String, Object?>{'id': 7},
    );

    expect(
        insert.sql, 'INSERT INTO "accounts" ("name", "balance") VALUES (?, ?)');
    expect(insert.binds, <Object?>['Ada', 10]);
    expect(update.sql,
        'UPDATE "accounts" SET "name" = ?, "balance" = ? WHERE "id" = ?');
    expect(update.binds, <Object?>['Ada', 10, 7]);
  });

  test('serializes reads on one connection', () async {
    final SqliteQueryProvider provider = SqliteQueryProvider.inMemory();
    addTearDown(provider.dispose);
    provider.execute('CREATE TABLE values_table (value INTEGER)');
    provider.execute('INSERT INTO values_table (value) VALUES (1)');
    final SqliteReadQueue queue = SqliteReadQueue(provider);

    final List<List<Row>> rows = await Future.wait(<Future<List<Row>>>[
      queue.select(SqliteQuery.select('SELECT value FROM values_table')),
      queue.select(SqliteQuery.select('SELECT value FROM values_table')),
    ]);

    expect(rows[0].single['value'], 1);
    expect(rows[1].single['value'], 1);
  });

  test('round-robins reads across independent providers', () async {
    final SqliteQueryProvider first = SqliteQueryProvider.inMemory();
    final SqliteQueryProvider second = SqliteQueryProvider.inMemory();
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    first.execute('CREATE TABLE values_table (value INTEGER)');
    second.execute('CREATE TABLE values_table (value INTEGER)');
    first.execute('INSERT INTO values_table (value) VALUES (1)');
    second.execute('INSERT INTO values_table (value) VALUES (2)');

    final SqliteReadPool pool = SqliteReadPool(<SqliteQueryProvider>[
      first,
      second,
    ]);

    final List<Row> firstRows =
        await pool.select(SqliteQuery.select('SELECT value FROM values_table'));
    final List<Row> secondRows =
        await pool.select(SqliteQuery.select('SELECT value FROM values_table'));

    expect(pool.length, 2);
    expect(firstRows.single['value'], 1);
    expect(secondRows.single['value'], 2);
  });
}
