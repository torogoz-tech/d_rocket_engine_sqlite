/// Converts one Dart value to and from a SQLite-compatible value.
class SqliteValueConverter<T> {
  const SqliteValueConverter({required this.encode, required this.decode});

  final Object? Function(T value) encode;
  final T Function(Object? value) decode;
}
