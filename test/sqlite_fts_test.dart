import 'package:d_rocket_engine_sqlite/d_rocket_engine_sqlite.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  test('supports full-text search through a parameterized query', () {
    final SqliteQueryProvider provider = SqliteQueryProvider.inMemory();
    addTearDown(provider.dispose);
    provider.execute(
      'CREATE VIRTUAL TABLE documents USING fts5(title, body)',
    );
    provider.executeBatch(<SqliteQuery>[
      SqliteQuery.execute(
        'INSERT INTO documents(title, body) VALUES (?, ?)',
        binds: <Object?>['One', 'offline synchronization'],
      ),
      SqliteQuery.execute(
        'INSERT INTO documents(title, body) VALUES (?, ?)',
        binds: <Object?>['Two', 'unrelated content'],
      ),
    ]);

    final List<Row> rows = provider.selectQuery(SqliteQuery.select(
      'SELECT title FROM documents WHERE documents MATCH ?',
      binds: <Object?>['synchronization'],
    ));
    expect(rows, hasLength(1));
    expect(rows.single['title'], 'One');
  });
}
