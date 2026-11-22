import 'package:d_rocket_engine_sqlite/d_rocket_engine_sqlite.dart';
import 'package:test/test.dart';

import 'support/decimal_value.dart';

void main() {
  test('custom decimal converter is applied to companion binds', () {
    final SqliteValueConverters converters = SqliteValueConverters();
    converters.register<DecimalValue>(
      SqliteValueConverter<DecimalValue>(
        encode: (DecimalValue value) => value.value,
        decode: (Object? value) => DecimalValue(value! as String),
      ),
    );

    final SqliteQuery query = SqliteCompanion(
      table: 'payments',
      values: <String, Object?>{'amount': DecimalValue('12.30')},
      converters: converters,
    ).insertQuery();

    expect(query.binds, <Object?>['12.30']);
    expect(converters.decode<DecimalValue>('4.50').value, '4.50');
  });

  test('null companion values remain null', () {
    final SqliteValueConverters converters = SqliteValueConverters();
    converters.register<DateTime>(
      SqliteValueConverter<DateTime>(
        encode: (DateTime value) => value.toIso8601String(),
        decode: (Object? value) => DateTime.parse(value! as String),
      ),
    );

    final SqliteQuery query = SqliteCompanion(
      table: 'events',
      values: <String, Object?>{'timestamp': null},
      converters: converters,
    ).insertQuery();

    expect(query.binds.single, isNull);
  });
}

