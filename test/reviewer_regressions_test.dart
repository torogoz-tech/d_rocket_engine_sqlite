import 'package:d_rocket_engine_sqlite/d_rocket_engine_sqlite.dart';
import 'package:test/test.dart';

void main() {
  setUp(dRocketSqlite);
  tearDown(EngineRegistry.resetForTest);

  test('does not repeat an applied ADD COLUMN with an unsafe diff pending',
      () async {
    final SqliteQueryProvider provider = SqliteQueryProvider.inMemory();
    final EntityMeta versionOne = _booksMeta(<ColumnMeta>[
      _textColumn('title'),
      _textColumn('legacy', nullable: true),
    ]);
    final EntityMeta versionTwo = _booksMeta(<ColumnMeta>[
      _textColumn('title'),
      _textColumn('notes', nullable: true),
    ]);

    await AutoMigrator(
      provider: provider,
      entityMetas: <EntityMeta>[versionOne],
    ).run();
    final AutoMigrationResult firstUpgrade = await AutoMigrator(
      provider: provider,
      entityMetas: <EntityMeta>[versionTwo],
    ).run();
    expect(firstUpgrade.unsafe, isNotEmpty);

    final AutoMigrationResult secondUpgrade = await AutoMigrator(
      provider: provider,
      entityMetas: <EntityMeta>[versionTwo],
    ).run();
    expect(secondUpgrade.unsafe, isNotEmpty);
    final List<Map<String, Object?>> columns =
        provider.select('PRAGMA table_info("books")');
    expect(
      columns.where((Map<String, Object?> row) => row['name'] == 'notes'),
      hasLength(1),
    );
    await provider.disposeAsync();
  });

  test('auto-migration preserves the foreign-key ON DELETE action', () async {
    final SqliteQueryProvider provider = SqliteQueryProvider.inMemory();
    final EntityMeta wards =
        _booksMeta(<ColumnMeta>[_textColumn('name')], tableName: 'wards');
    final ColumnMeta wardId = ColumnMeta(
      sqlName: 'ward_id',
      dartField: 'wardId',
      dartType: int,
      isForeignKey: true,
      foreignTable: 'wards',
      foreignColumn: 'id',
      onDelete: OnDeleteAction.cascade,
      nullable: true,
    );
    final EntityMeta beds = _booksMeta(<ColumnMeta>[wardId], tableName: 'beds');

    await AutoMigrator(
      provider: provider,
      entityMetas: <EntityMeta>[wards, beds],
    ).run();

    final List<Map<String, Object?>> foreignKeys =
        provider.select('PRAGMA foreign_key_list("beds")');
    expect(foreignKeys.single['on_delete'], 'CASCADE');
    await provider.disposeAsync();
  });
}

EntityMeta _booksMeta(
  List<ColumnMeta> extra, {
  String tableName = 'books',
}) {
  final ColumnMeta id = ColumnMeta(
    sqlName: 'id',
    dartField: 'id',
    dartType: int,
    isPrimaryKey: true,
    isAutoIncrement: true,
  );
  return EntityMeta(
    tableName: tableName,
    columns: <ColumnMeta>[id, ...extra],
    insertableColumns: extra,
    updatableColumns: extra,
    primaryKey: id,
    primaryKeyIndex: 0,
    pkOf: (Object entity) => 0,
  );
}

ColumnMeta _textColumn(String name, {bool nullable = false}) => ColumnMeta(
      sqlName: name,
      dartField: name,
      dartType: String,
      nullable: nullable,
    );
