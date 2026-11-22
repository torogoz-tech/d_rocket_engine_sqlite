import 'query_provider.dart';
import 'sqlite_query.dart';
import 'sqlite_read_queue.dart';
import 'package:sqlite3/sqlite3.dart';

/// Distributes reads across caller-owned SQLite connections.
///
/// Each provider must own an independent connection. A host may create those
/// providers in separate isolates when its SQLite binding supports it; this
/// class deliberately does not create isolates or transfer database handles.
class SqliteReadPool {
  SqliteReadPool(Iterable<SqliteQueryProvider> providers)
      : _queues = providers.map(SqliteReadQueue.new).toList(growable: false) {
    if (_queues.isEmpty) {
      throw ArgumentError.value(
        providers,
        'providers',
        'At least one SQLite read provider is required',
      );
    }
  }

  final List<SqliteReadQueue> _queues;
  int _nextQueue = 0;

  /// Number of independent read connections in the pool.
  int get length => _queues.length;

  /// Executes a read on the next connection using round-robin scheduling.
  Future<List<Row>> select(SqliteQuery query) {
    final SqliteReadQueue queue = _queues[_nextQueue];
    _nextQueue = (_nextQueue + 1) % _queues.length;
    return queue.select(query);
  }
}
