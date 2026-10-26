import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/inventory_math.dart';
import '../domain/inventory_status.dart';
import '../domain/inventory_unit.dart';
import '../domain/order_suggestion.dart';
import 'database/database.dart';
import 'sync/cloud_sync.dart';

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
  InventoryRepository(this._db, {this.cloud});

  final AppDatabase _db;
  final CloudSync? cloud;

  Future<InventorySession> startSession({String? note}) async {
    final now = DateTime.now();
    final session = InventorySessionsCompanion.insert(
      id: _uuid.v4(),
      startedAt: now,
      note: Value(note),
      updatedAt: Value(now),
    );
    await _db.into(_db.inventorySessions).insert(session);
    final saved = await (_db.select(_db.inventorySessions)
          ..where((s) => s.id.equals(session.id.value)))
        .getSingle();
    await cloud?.pushSession(saved);
    return saved;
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
  }) async {
    await cloud?.deleteLine(sessionId: sessionId, articleId: articleId);
    await (_db.delete(_db.inventoryLines)
          ..where(
            (l) => l.sessionId.equals(sessionId) & l.articleId.equals(articleId),
          ))
        .go();
  }

  Future<void> upsertLine({
    required String sessionId,
    required String articleId,
    required double countedQuantity,
  }) async {
    final now = DateTime.now();
    await _db.into(_db.inventoryLines).insertOnConflictUpdate(
          InventoryLinesCompanion.insert(
            sessionId: sessionId,
            articleId: articleId,
            countedQuantity: countedQuantity,
            updatedAt: Value(now),
          ),
        );
    await cloud?.pushLine(
      InventoryLine(
        sessionId: sessionId,
        articleId: articleId,
        countedQuantity: countedQuantity,
        updatedAt: now,
      ),
    );
  }

  Future<void> completeSession(String sessionId) async {
    final now = DateTime.now();
    await (_db.update(_db.inventorySessions)
          ..where((s) => s.id.equals(sessionId)))
        .write(
      InventorySessionsCompanion(
        completedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    final counts = await linesForSession(sessionId);
    final articles = await _db.select(_db.articles).get();
    final changed = <Article>[];
    for (final article in articles) {
      if (shouldClearManualOrder(
        manualOrder: article.manualOrder,
        targetQuantity: article.targetQuantity,
        countedQuantity: counts[article.id],
      )) {
        await (_db.update(_db.articles)..where((a) => a.id.equals(article.id)))
            .write(
          ArticlesCompanion(
            manualOrder: const Value(false),
            updatedAt: Value(now),
          ),
        );
        final saved = await (_db.select(_db.articles)
              ..where((a) => a.id.equals(article.id)))
            .getSingle();
        changed.add(saved);
      }
    }
    final session = await (_db.select(_db.inventorySessions)
          ..where((s) => s.id.equals(sessionId)))
        .getSingleOrNull();
    if (session != null) await cloud?.pushSession(session);
    if (changed.isNotEmpty) await cloud?.pushArticles(changed);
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
