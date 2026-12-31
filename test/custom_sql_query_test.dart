import 'package:d_rocket_engine_sqlite/d_rocket_engine_sqlite.dart';
import 'package:test/test.dart';

void main() {
  test('SqliteQuery validates parameterized custom SQL', () {
    final SqliteQuery query = SqliteQuery.select(
      'SELECT name FROM users WHERE id = ?',
      binds: <Object?>[7],
    );
    expect(query.expectsRows, isTrue);
    expect(query.binds, <Object?>[7]);
    expect(() => SqliteQuery.select('SELECT 1; SELECT 2'), throwsArgumentError);
  });

  test('provider executes custom select and command queries', () {
    final SqliteQueryProvider provider = SqliteQueryProvider.inMemory();
    provider.execute('CREATE TABLE users (id INTEGER, name TEXT)');
    provider.executeQuery(
      SqliteQuery.execute(
        'INSERT INTO users (id, name) VALUES (?, ?)',
        binds: <Object?>[7, 'Ada'],
      ),
    );

    final List<Map<String, Object?>> rows = provider.selectQuery(
      SqliteQuery.select(
        'SELECT name FROM users WHERE id = ?',
        binds: <Object?>[7],
      ),
    );
    expect(rows.single['name'], 'Ada');
    provider.dispose();
  });

  test('provider exposes a parameterized SQLite query plan', () {
    final SqliteQueryProvider provider = SqliteQueryProvider.inMemory();
    provider.execute('CREATE TABLE users (id INTEGER, name TEXT)');
    provider.execute('CREATE INDEX users_id ON users (id)');

    final List<SqliteQueryPlanStep> plan = provider.explainQuery(
      SqliteQuery.select(
        'SELECT name FROM users WHERE id = ?;',
        binds: <Object?>[7],
      ),
    );
    expect(plan.single.toJson()['detail'], contains('INDEX'));

    expect(plan, isNotEmpty);
    expect(plan.single.detail, contains('users'));
    expect(
        () => provider.explainQuery(SqliteQuery.execute('DELETE FROM users')),
        throwsArgumentError);
    provider.dispose();
  });
}
