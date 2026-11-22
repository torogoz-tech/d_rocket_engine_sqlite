import 'sqlite_query.dart';
import 'query_provider.dart';
import 'package:sqlite3/sqlite3.dart';

/// Serializes read operations over one SQLite connection.
///
/// SQLite connections are synchronous in `package:sqlite3`; this queue makes
/// the ordering explicit for async callers and guarantees that a later read
/// is not interleaved with an earlier read on the same connection.
class SqliteReadQueue {
  SqliteReadQueue(this.provider);

  final SqliteQueryProvider provider;
  Future<void> _tail = Future<void>.value();

  Future<List<Row>> select(SqliteQuery query) {
    late final Future<List<Row>> operation;
    operation = _tail.then<List<Row>>((_) => provider.selectQuery(query));
    _tail = operation.then<void>((_) {}, onError: (_, __) {});
    return operation;
  }
}
