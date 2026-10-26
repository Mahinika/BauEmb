import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/inventory_math.dart';
import '../domain/inventory_status.dart';
import '../domain/inventory_unit.dart';
import '../domain/order_suggestion.dart';
import 'database/database.dart';

const _uuid = Uuid();

class InventoryLineView {
  InventoryLineView({
    required this.article,
    required this.countedQuantity,
  });

  final Article article;
  final double countedQuantity;

  InventoryUnit get unit => InventoryUnit.values.byName(article.unit);

  double get delta => inventoryDelta(
        targetQuantity: article.targetQuantity,
        countedQuantity: countedQuantity,
      );

  StockStatus get status => StockStatus.fromDelta(delta);
}

class InventoryRepository {
  InventoryRepository(this._db);

  final AppDatabase _db;

  Future<InventorySession> startSession({String? note}) async {
    final session = InventorySessionsCompanion.insert(
      id: _uuid.v4(),
      startedAt: DateTime.now(),
      note: Value(note),
    );
    await _db.into(_db.inventorySessions).insert(session);
    return (_db.select(_db.inventorySessions)
          ..where((s) => s.id.equals(session.id.value)))
        .getSingle();
  }

  Future<InventorySession?> activeSession() {
    return (_db.select(_db.inventorySessions)
          ..where((s) => s.completedAt.isNull())
          ..orderBy([
            (s) => OrderingTerm(
                  expression: s.startedAt,
                  mode: OrderingMode.desc,
                ),
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<void> deleteLine({
    required String sessionId,
    required String articleId,
  }) {
    return (_db.delete(_db.inventoryLines)
          ..where(
            (l) => l.sessionId.equals(sessionId) & l.articleId.equals(articleId),
          ))
        .go();
  }

  Future<void> upsertLine({
    required String sessionId,
    required String articleId,
    required double countedQuantity,
  }) {
    return _db.into(_db.inventoryLines).insertOnConflictUpdate(
          InventoryLinesCompanion.insert(
            sessionId: sessionId,
            articleId: articleId,
            countedQuantity: countedQuantity,
          ),
        );
  }

  Future<void> completeSession(String sessionId) async {
    await (_db.update(_db.inventorySessions)
          ..where((s) => s.id.equals(sessionId)))
        .write(
      InventorySessionsCompanion(
        completedAt: Value(DateTime.now()),
      ),
    );
    final counts = await linesForSession(sessionId);
    final articles = await _db.select(_db.articles).get();
    for (final article in articles) {
      if (shouldClearManualOrder(
        manualOrder: article.manualOrder,
        targetQuantity: article.targetQuantity,
        countedQuantity: counts[article.id],
      )) {
        await (_db.update(_db.articles)..where((a) => a.id.equals(article.id)))
            .write(const ArticlesCompanion(manualOrder: Value(false)));
      }
    }
  }

  Future<Map<String, double>> linesForSession(String sessionId) async {
    final lines = await (_db.select(_db.inventoryLines)
          ..where((l) => l.sessionId.equals(sessionId)))
        .get();
    return {for (final l in lines) l.articleId: l.countedQuantity};
  }

  Future<List<InventoryLineView>> summaryForSession(String sessionId) async {
    final articles = await (_db.select(_db.articles)
          ..orderBy([
            (a) => OrderingTerm(expression: a.sortOrder),
            (a) => OrderingTerm(expression: a.name),
          ]))
        .get();
    final counts = await linesForSession(sessionId);
    return articles
        .where((a) => counts.containsKey(a.id))
        .map(
          (a) => InventoryLineView(
            article: a,
            countedQuantity: counts[a.id]!,
          ),
        )
        .toList();
  }
}
