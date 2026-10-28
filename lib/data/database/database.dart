import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

class Articles extends Table {
  TextColumn get id => text()();
  TextColumn get supplier => text()();
  TextColumn get sku => text()();
  TextColumn get name => text()();
  TextColumn get productUrl => text().nullable()();
  TextColumn get unit => text()();
  IntColumn get piecesPerPallet => integer().nullable()();
  RealColumn get unitPriceExVat => real().nullable()();
  TextColumn get priceUnitLabel => text().nullable()();
  RealColumn get targetQuantity => real()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  TextColumn get notes => text().nullable()();
  BoolColumn get manualOrder =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get orderedAt => dateTime().nullable()();
  TextColumn get orderedBy => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class InventorySessions extends Table {
  TextColumn get id => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get startedBy => text().nullable()();
  TextColumn get completedBy => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class InventoryLines extends Table {
  TextColumn get sessionId => text().references(InventorySessions, #id)();
  TextColumn get articleId => text().references(Articles, #id)();
  RealColumn get countedQuantity => real()();
  TextColumn get countedBy => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {sessionId, articleId};
}

class SyncMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(tables: [Articles, InventorySessions, InventoryLines, SyncMeta])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? _openConnection());

  AppDatabase.forTesting(super.executor);

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'bau_emb');
  }

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2 &&
              !await _hasColumn(
                articles.actualTableName,
                articles.manualOrder.name,
              )) {
            await m.addColumn(articles, articles.manualOrder);
          }
          if (from < 3) {
            // SQLite rejects ALTER TABLE defaults that call strftime.
            await _addUpdatedAt(articles.actualTableName);
            await _addUpdatedAt(inventorySessions.actualTableName);
            await _addUpdatedAt(inventoryLines.actualTableName);
            if (!await _hasTable(syncMeta.actualTableName)) {
              await m.createTable(syncMeta);
            }
          }
          if (from < 4) {
            if (!await _hasColumn(
              articles.actualTableName,
              articles.unitPriceExVat.name,
            )) {
              await m.addColumn(articles, articles.unitPriceExVat);
            }
            if (!await _hasColumn(
              articles.actualTableName,
              articles.priceUnitLabel.name,
            )) {
              await m.addColumn(articles, articles.priceUnitLabel);
            }
          }
          if (from < 5) {
            if (!await _hasColumn(
              articles.actualTableName,
              articles.orderedAt.name,
            )) {
              await m.addColumn(articles, articles.orderedAt);
            }
            if (!await _hasColumn(
              articles.actualTableName,
              articles.orderedBy.name,
            )) {
              await m.addColumn(articles, articles.orderedBy);
            }
            if (!await _hasColumn(
              inventorySessions.actualTableName,
              inventorySessions.startedBy.name,
            )) {
              await m.addColumn(inventorySessions, inventorySessions.startedBy);
            }
            if (!await _hasColumn(
              inventorySessions.actualTableName,
              inventorySessions.completedBy.name,
            )) {
              await m.addColumn(
                inventorySessions,
                inventorySessions.completedBy,
              );
            }
            if (!await _hasColumn(
              inventoryLines.actualTableName,
              inventoryLines.countedBy.name,
            )) {
              await m.addColumn(inventoryLines, inventoryLines.countedBy);
            }
          }
        },
      );

  Future<void> _addUpdatedAt(String table) async {
    if (await _hasColumn(table, 'updated_at')) return;
    await customStatement(
      'ALTER TABLE "$table" ADD COLUMN "updated_at" INTEGER NOT NULL DEFAULT 0',
    );
    await customStatement(
      "UPDATE \"$table\" SET \"updated_at\" = CAST(strftime('%s', 'now') AS INTEGER)",
    );
  }

  Future<bool> _hasColumn(String table, String column) async {
    final rows = await customSelect('PRAGMA table_info($table)').get();
    return rows.any((row) => row.read<String>('name') == column);
  }

  Future<bool> _hasTable(String table) async {
    final rows = await customSelect(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
      variables: [Variable.withString(table)],
    ).get();
    return rows.isNotEmpty;
  }

  Future<void> clearUserData() {
    return transaction(() async {
      await delete(inventoryLines).go();
      await delete(inventorySessions).go();
      await delete(articles).go();
      await delete(syncMeta).go();
    });
  }

  Future<String?> meta(String key) async {
    final row = await (select(syncMeta)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> setMeta(String key, String value) {
    return into(syncMeta).insertOnConflictUpdate(
      SyncMetaCompanion.insert(key: key, value: value),
    );
  }

  Future<int> articleCount() async {
    final countExp = articles.id.count();
    final query = selectOnly(articles)..addColumns([countExp]);
    final row = await query.getSingle();
    return row.read(countExp) ?? 0;
  }

  Future<InventorySession?> latestCompletedSession() {
    return (select(inventorySessions)
          ..where((t) => t.completedAt.isNotNull())
          ..orderBy([
            (t) => OrderingTerm(
                  expression: t.completedAt,
                  mode: OrderingMode.desc,
                ),
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Senaste räknade antal per artikel (från senaste avslutade session som har rad).
  Future<Map<String, double>> latestCountedQuantitiesByArticle() async {
    const query = '''
SELECT il.article_id AS article_id, il.counted_quantity AS counted_quantity
FROM inventory_lines il
INNER JOIN inventory_sessions s ON s.id = il.session_id
WHERE s.completed_at IS NOT NULL
AND s.completed_at = (
  SELECT MAX(s2.completed_at)
  FROM inventory_lines il2
  INNER JOIN inventory_sessions s2 ON s2.id = il2.session_id
  WHERE il2.article_id = il.article_id AND s2.completed_at IS NOT NULL
)
''';
    final rows = await customSelect(
      query,
      readsFrom: {inventoryLines, inventorySessions},
    ).get();
    return {
      for (final row in rows)
        row.read<String>('article_id'): row.read<double>('counted_quantity'),
    };
  }

  Stream<List<Article>> watchArticlesOrdered() {
    return (select(articles)
          ..orderBy([
            (t) => OrderingTerm(expression: t.sortOrder),
            (t) => OrderingTerm(expression: t.name),
          ]))
        .watch();
  }
}
