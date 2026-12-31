import 'package:d_rocket_engine_sqlite/d_rocket_engine_sqlite.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  test('executes a CTE and a window function through typed raw SQL', () async {
    final SqliteQueryProvider provider = SqliteQueryProvider.inMemory();
    addTearDown(provider.dispose);
    provider.execute(
        'CREATE TABLE sales (id INTEGER, account TEXT, amount INTEGER)');
    provider.executeBatch(<SqliteQuery>[
      SqliteQuery.execute(
        'INSERT INTO sales VALUES (?, ?, ?)',
        binds: <Object?>[1, 'a', 10],
      ),
      SqliteQuery.execute(
        'INSERT INTO sales VALUES (?, ?, ?)',
        binds: <Object?>[2, 'a', 20],
      ),
      SqliteQuery.execute(
        'INSERT INTO sales VALUES (?, ?, ?)',
        binds: <Object?>[3, 'b', 7],
      ),
    ]);

    final List<Row> rows = provider.selectQuery(SqliteQuery.select('''
      WITH totals AS (
        SELECT account, SUM(amount) AS total
        FROM sales
        GROUP BY account
      )
      SELECT account, total,
             ROW_NUMBER() OVER (ORDER BY total DESC) AS position
      FROM totals
      ORDER BY position
    '''));

    expect(rows, hasLength(2));
    expect(rows[0]['account'], 'a');
    expect(rows[0]['total'], 30);
    expect(rows[0]['position'], 1);
    expect(rows[1]['account'], 'b');

    final List<String> accounts = provider.selectMapped<String>(
      SqliteQuery.select(
        'SELECT account FROM sales GROUP BY account ORDER BY account',
      ),
      (Row row) => row['account']! as String,
    );
    expect(accounts, <String>['a', 'b']);

    final List<int> asyncTotals = await provider.selectMappedAsync<int>(
      SqliteQuery.select(
        'SELECT total FROM (SELECT SUM(amount) AS total FROM sales)',
      ),
      (Row row) => row['total']! as int,
    );
    expect(asyncTotals, <int>[37]);
  });
}
