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
  RealColumn get targetQuantity => real()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  TextColumn get notes => text().nullable()();
  BoolColumn get manualOrder =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class InventorySessions extends Table {
  TextColumn get id => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class InventoryLines extends Table {
  TextColumn get sessionId => text().references(InventorySessions, #id)();
  TextColumn get articleId => text().references(Articles, #id)();
  RealColumn get countedQuantity => real()();

  @override
  Set<Column<Object>> get primaryKey => {sessionId, articleId};
}

@DriftDatabase(tables: [Articles, InventorySessions, InventoryLines])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? _openConnection());

  AppDatabase.forTesting(super.executor);

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'bau_emb');
  }

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(articles, articles.manualOrder);
          }
        },
      );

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

  Stream<List<Article>> watchArticlesOrdered() {
    return (select(articles)
          ..orderBy([
            (t) => OrderingTerm(expression: t.sortOrder),
            (t) => OrderingTerm(expression: t.name),
          ]))
        .watch();
  }
}
