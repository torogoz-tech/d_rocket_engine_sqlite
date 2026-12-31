import 'package:d_rocket_engine_sqlite/d_rocket_engine_sqlite.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  test('supports views and triggers through the typed command boundary', () {
    final SqliteQueryProvider provider = SqliteQueryProvider.inMemory();
    addTearDown(provider.dispose);
    provider
        .execute('CREATE TABLE events (id INTEGER PRIMARY KEY, value TEXT)');
    provider
        .execute('CREATE TABLE event_audit (event_id INTEGER, action TEXT)');
    provider.execute('''
      CREATE TRIGGER events_insert_audit
      AFTER INSERT ON events
      BEGIN
        INSERT INTO event_audit(event_id, action) VALUES (NEW.id, 'insert');
      END
    ''');
    provider
        .execute('CREATE VIEW event_values AS SELECT id, value FROM events');

    provider.executeQuery(SqliteQuery.execute(
      'INSERT INTO events(id, value) VALUES (?, ?)',
      binds: <Object?>[1, 'created'],
    ));

    final List<Row> viewRows = provider.selectQuery(
      SqliteQuery.select('SELECT * FROM event_values'),
    );
    final List<Row> auditRows = provider.selectQuery(
      SqliteQuery.select('SELECT * FROM event_audit'),
    );
    expect(viewRows.single['value'], 'created');
    expect(auditRows.single['action'], 'insert');
  });
}
