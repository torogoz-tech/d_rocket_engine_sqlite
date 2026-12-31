import 'package:d_rocket_engine_sqlite/d_rocket_engine_sqlite.dart';
import 'package:test/test.dart';

void main() {
  setUp(dRocketSqlite);

  test('identity logout clears the configured SQLite sync queue', () async {
    final IdentitySessionManager identity = IdentitySessionManager(
      session: IdentitySession(
        accessToken: 'secret',
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
    final Db db = await Db.inMemory(identity: identity);
    try {
      db.provider.execute('''
        CREATE TABLE IF NOT EXISTS d_rocket_sync_queue (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          table_name TEXT NOT NULL,
          pk TEXT NOT NULL,
          change_type TEXT NOT NULL,
          payload_json TEXT,
          version INTEGER NOT NULL,
          created_at INTEGER NOT NULL
        )
      ''');
      db.provider.execute(
        'INSERT INTO d_rocket_sync_queue '
        '(table_name, pk, change_type, payload_json, version, created_at) '
        'VALUES (?, ?, ?, ?, ?, ?)',
        <Object?>[
          'accounts',
          '1',
          'upsert',
          '{"balance":10}',
          1,
          DateTime.now().millisecondsSinceEpoch,
        ],
      );

      await identity.logout();

      expect(await db.pendingSyncChanges(), isEmpty);
      expect(
        db.provider.select('SELECT * FROM d_rocket_sync_queue'),
        isEmpty,
      );
    } finally {
      await db.close();
      await identity.dispose();
    }
  });
}
