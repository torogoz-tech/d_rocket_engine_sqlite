import 'sqlite_value_converter.dart';

/// Registry for application-defined SQLite value conversions.
class SqliteValueConverters {
  final Map<Type, SqliteValueConverter<Object?>> _converters =
      <Type, SqliteValueConverter<Object?>>{};

  /// Registers or replaces the converter for [T].
  void register<T>(SqliteValueConverter<T> converter) {
    _converters[T] = SqliteValueConverter<Object?>(
      encode: (Object? value) => converter.encode(value as T),
      decode: (Object? value) => converter.decode(value),
    );
  }

  /// Encodes a value when a converter for its runtime type exists.
  Object? encode(Object? value) {
    if (value == null) return null;
    final SqliteValueConverter<Object?>? converter =
        _converters[value.runtimeType];
    return converter == null ? value : converter.encode(value);
  }

  /// Decodes a database value using the converter registered for [T].
  T decode<T>(Object? value) {
    final SqliteValueConverter<Object?>? converter = _converters[T];
    if (converter == null) return value as T;
    return converter.decode(value) as T;
  }
}
