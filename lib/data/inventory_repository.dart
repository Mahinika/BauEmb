import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/inventory_math.dart';
import '../domain/inventory_status.dart';
import '../domain/inventory_unit.dart';
import '../domain/order_suggestion.dart';
import '../domain/restock_forecast.dart';
import 'database/database.dart';
import 'sync/cloud_sync.dart';
import 'trash/line_trash_store.dart';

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

/// En artikel som behöver beställas nu, med prognos och förslag på mängd.
class ForecastOrder {
  ForecastOrder({
    required this.line,
    required this.leadTime,
    required this.forecast,
    this.suggestedQuantity,
  });

  final InventoryLineView line;
  final LeadTime leadTime;
  final RestockForecast forecast;
  final double? suggestedQuantity;

  Article get article => line.article;

  InventoryUnit get unit => line.unit;
}

class InventoryRepository {
  InventoryRepository(this._db, {this.cloud, this.actorUid});

  final AppDatabase _db;
  final CloudSync? cloud;
  final String? actorUid;

  Stream<InventorySession?> watchActiveSession() {
    return (_db.select(_db.inventorySessions)
          ..where((s) => s.completedAt.isNull())
          ..orderBy([
            (s) => OrderingTerm(
                  expression: s.startedAt,
                  mode: OrderingMode.desc,
                ),
          ])
          ..limit(1))
        .watchSingleOrNull();
  }

  Stream<List<InventoryLine>> watchLinesForSession(String sessionId) {
    return (_db.select(_db.inventoryLines)
          ..where((l) => l.sessionId.equals(sessionId)))
        .watch();
  }

  Future<List<InventorySession>> completedSessions() async {
    final sessions = await (_db.select(_db.inventorySessions)
          ..where((s) => s.completedAt.isNotNull())
          ..orderBy([
            (s) => OrderingTerm(
                  expression: s.completedAt,
                  mode: OrderingMode.desc,
                ),
          ]))
        .get();
    final withLines = <InventorySession>[];
    for (final session in sessions) {
      final lineCount = await (_db.selectOnly(_db.inventoryLines)
            ..addColumns([_db.inventoryLines.sessionId.count()])
            ..where(_db.inventoryLines.sessionId.equals(session.id)))
          .getSingle();
      final n = lineCount.read(_db.inventoryLines.sessionId.count()) ?? 0;
      if (n > 0) withLines.add(session);
    }
    return withLines;
  }

  Future<InventorySession> startSession({String? note}) async {
    final existing = await activeSession();
    if (existing != null) return existing;

    final now = DateTime.now();
    final session = InventorySessionsCompanion.insert(
      id: _uuid.v4(),
      startedAt: now,
      note: Value(note),
      startedBy: Value(actorUid),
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
    // Spara undan räkningen först, så ett feltryck med handskar går att ångra.
    final existing = await (_db.select(_db.inventoryLines)
          ..where((l) => l.sessionId.equals(sessionId))
          ..where((l) => l.articleId.equals(articleId)))
        .getSingleOrNull();
    if (existing != null) {
      final article = await (_db.select(_db.articles)
            ..where((a) => a.id.equals(articleId)))
          .getSingleOrNull();
      await LineTrashStore(_db).save(
        TrashedLine(
          sessionId: sessionId,
          articleId: articleId,
          articleName: article?.name ?? articleId,
          quantity: existing.countedQuantity,
          unit: article?.unit ?? 'piece',
          deletedAt: DateTime.now(),
        ),
      );
    }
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
    // Räknas raden igen är en gammal papperskorgspost inaktuell.
    await LineTrashStore(_db).remove(
      sessionId: sessionId,
      articleId: articleId,
    );
    await _db.into(_db.inventoryLines).insertOnConflictUpdate(
          InventoryLinesCompanion.insert(
            sessionId: sessionId,
            articleId: articleId,
            countedQuantity: countedQuantity,
            countedBy: Value(actorUid),
            updatedAt: Value(now),
          ),
        );
    await cloud?.pushLine(
      InventoryLine(
        sessionId: sessionId,
        articleId: articleId,
        countedQuantity: countedQuantity,
        countedBy: actorUid,
        updatedAt: now,
      ),
    );
  }

  Future<void> cancelSession(String sessionId) async {
    final lines = await (_db.select(_db.inventoryLines)
          ..where((l) => l.sessionId.equals(sessionId)))
        .get();
    for (final line in lines) {
      await cloud?.deleteLine(
        sessionId: sessionId,
        articleId: line.articleId,
      );
    }
    await cloud?.deleteSession(sessionId);
    await (_db.delete(_db.inventoryLines)
          ..where((l) => l.sessionId.equals(sessionId)))
        .go();
    await (_db.delete(_db.inventorySessions)
          ..where((s) => s.id.equals(sessionId)))
        .go();
  }

  Future<void> completeSession(String sessionId) async {
    final counts = await linesForSession(sessionId);
    if (counts.isEmpty) {
      throw StateError('Cannot complete inventory without counts');
    }
    final now = DateTime.now();
    await (_db.update(_db.inventorySessions)
          ..where((s) => s.id.equals(sessionId)))
        .write(
      InventorySessionsCompanion(
        completedAt: Value(now),
        completedBy: Value(actorUid),
        updatedAt: Value(now),
      ),
    );
    final articles = await _db.select(_db.articles).get();
    final changed = <Article>[];
    for (final article in articles) {
      final counted = counts[article.id];
      var patchNeeded = false;
      var manualOrder = article.manualOrder;
      var orderedAt = article.orderedAt;
      var orderedBy = article.orderedBy;
      if (shouldClearManualOrder(
        manualOrder: article.manualOrder,
        targetQuantity: article.targetQuantity,
        countedQuantity: counted,
      )) {
        manualOrder = false;
        patchNeeded = true;
      }
      if (shouldClearOrdered(
        orderedAt: article.orderedAt,
        targetQuantity: article.targetQuantity,
        countedQuantity: counted,
      )) {
        orderedAt = null;
        orderedBy = null;
        patchNeeded = true;
      }
      if (!patchNeeded) continue;
      await (_db.update(_db.articles)..where((a) => a.id.equals(article.id)))
          .write(
        ArticlesCompanion(
          manualOrder: Value(manualOrder),
          orderedAt: Value(orderedAt),
          orderedBy: Value(orderedBy),
          updatedAt: Value(now),
        ),
      );
      final saved = await (_db.select(_db.articles)
            ..where((a) => a.id.equals(article.id)))
          .getSingle();
      changed.add(saved);
    }
    final session = await (_db.select(_db.inventorySessions)
          ..where((s) => s.id.equals(sessionId)))
        .getSingleOrNull();
    if (session != null) await cloud?.pushSession(session);
    if (changed.isNotEmpty) await cloud?.pushArticles(changed);
  }

  /// Rensar gamla inventeringar: räkningar och session, lokalt och i molnet.
  ///
  /// Används av "Rensa gamla inventeringar" i historiken. Molnanropen köas om
  /// de misslyckas, så inget återuppstår vid nästa synk.
  Future<int> purgeSessions(List<String> sessionIds) async {
    var removed = 0;
    for (final id in sessionIds) {
      final lines = await (_db.select(_db.inventoryLines)
            ..where((l) => l.sessionId.equals(id)))
          .get();
      await cloud?.deleteSessionWithLines(
        sessionId: id,
        articleIds: [for (final line in lines) line.articleId],
      );
      await (_db.delete(_db.inventoryLines)
            ..where((l) => l.sessionId.equals(id)))
          .go();
      await (_db.delete(_db.inventorySessions)
            ..where((s) => s.id.equals(id)))
          .go();
      removed++;
    }
    return removed;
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
