import 'dart:io';

import 'package:d_rocket_engine_sqlite/d_rocket_engine_sqlite.dart';
import 'package:test/test.dart';

void main() {
  setUp(dRocketSqlite);

  for (final discard in [false, true]) {
    test('logout closes owner handle and respects discard=$discard', () async {
      final dir = await Directory.systemTemp.createTemp('logout-');
      addTearDown(() => dir.delete(recursive: true));
      final path = '${dir.path}/owner.db';
      final IdentitySessionManager identity = IdentitySessionManager(
        session: IdentitySession(
          accessToken: 'secret',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );
      final Db db = await Db.open(
          path: path, identity: identity, clearPendingOnLogout: discard);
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

        expect(await db.pendingSyncChanges(), hasLength(1));
        await identity.logout();
        await expectLater(db.pendingSyncChanges(), throwsStateError);

        expect(db.isOpen, isFalse);
        final reopened = await Db.open(path: path);
        addTearDown(reopened.close);
        expect(await reopened.pendingSyncChanges(), hasLength(discard ? 0 : 1));
      } finally {
        await db.close();
        await identity.dispose();
      }
    });
  }
}
