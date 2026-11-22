import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../domain/article_price.dart';
import '../domain/article_lookup_patch.dart';
import '../domain/article_price_patch.dart';
import '../domain/inventory_unit.dart';
import '../domain/product_lookup_result.dart';
import '../domain/supplier.dart';
import '../strings_sv.dart';
import 'product_lookup/product_lookup_enrich.dart';
import 'product_lookup/product_lookup_service.dart';
import 'catalog_import.dart';
import 'database/database.dart';
import 'sync/cloud_sync.dart';
import 'trash/trash_store.dart';

class ArticleView {
  ArticleView({
    required this.article,
    this.lastCountedQuantity,
  });

  final Article article;
  final double? lastCountedQuantity;

  Supplier get supplier => Supplier.values.byName(article.supplier);

  InventoryUnit get unit => InventoryUnit.values.byName(article.unit);
}

class ArticleCountSnapshot {
  const ArticleCountSnapshot({
    required this.countedAt,
    required this.quantity,
  });

  final DateTime countedAt;
  final double quantity;
}

class ArticleRepository {
  ArticleRepository(
    this._db, {
    this.cloud,
    this._lookup,
  });

  final AppDatabase _db;
  final CloudSync? cloud;
  final ProductLookupService? _lookup;

  Stream<List<ArticleView>> watchArticlesWithLatestCounts() {
    Future<List<ArticleView>> snapshot() async {
      final articles = await (_db.select(_db.articles)
            ..orderBy([
              (t) => OrderingTerm(expression: t.sortOrder),
              (t) => OrderingTerm(expression: t.name),
            ]))
          .get();
      final counts = await _db.latestCountedQuantitiesByArticle();
      return [
        for (final a in articles)
          ArticleView(
            article: a,
            lastCountedQuantity: counts[a.id],
          ),
      ];
    }

    return Stream.multi((controller) async {
      Future<void> emit() async {
        if (controller.isClosed) return;
        controller.add(await snapshot());
      }

      final subs = <StreamSubscription<dynamic>>[];
      subs.add(_db.watchArticlesOrdered().listen((_) => emit()));
      subs.add(
        (_db.select(_db.inventoryLines)).watch().listen((_) => emit()),
      );
      subs.add(
        (_db.select(_db.inventorySessions)).watch().listen((_) => emit()),
      );
      await emit();
      controller.onCancel = () {
        for (final sub in subs) {
          sub.cancel();
        }
      };
    });
  }

  Future<Article?> getById(String id) {
    return (_db.select(_db.articles)..where((a) => a.id.equals(id)))
        .getSingleOrNull();
  }

  Future<void> upsert(ArticlesCompanion companion, {bool backup = true}) async {
    final id = companion.id.value;
    final sync = cloud;
    final row = companion.copyWith(updatedAt: Value(DateTime.now()));
    await _db.into(_db.articles).insertOnConflictUpdate(row);
    if (!backup || sync == null) return;
    final saved = await getById(id);
    if (saved != null) await sync.pushArticle(saved);
  }

  Future<void> deleteById(String id) async {
    // Spara undan raden först så att raderingen går att ångra.
    final row = await getById(id);
    if (row != null) await TrashStore(_db).save(row);
    await cloud?.deleteArticle(id);
    await (_db.delete(_db.articles)..where((a) => a.id.equals(id))).go();
  }

  Future<ArticleLookupPatch?> fetchPiecesPerPallet({
    required Supplier supplier,
    required String sku,
    ProductLookupService? lookup,
  }) async {
    final service = lookup ?? _lookup ?? ProductLookupService.shared();
    try {
      final response = await service.lookup(supplier: supplier, sku: sku);
      final picked = pickLookupResult(response, sku);
      final ppp = picked?.piecesPerPallet;
      if (picked == null || ppp == null) return null;
      return ArticleLookupPatch(
        piecesPerPallet: ppp,
        unitHint: picked.unitHint,
      );
    } on ProductLookupException {
      return null;
    }
  }

  Future<ArticlePricePatch?> fetchUnitPrice({
    required Supplier supplier,
    required String sku,
    ProductLookupService? lookup,
  }) async {
    final service = lookup ?? _lookup ?? ProductLookupService.shared();
    try {
      final response = await service.lookup(supplier: supplier, sku: sku);
      final picked = pickLookupResult(response, sku);
      final price = picked?.unitPriceExVat;
      if (picked == null || price == null) return null;
      return ArticlePricePatch(
        unitPriceExVat: price,
        priceUnitLabel: canonicalPriceUnitSuffix(picked.priceUnitLabel),
      );
    } on ProductLookupException {
      return null;
    }
  }

  Future<void> applyUnitPrice(
    String id, {
    required double unitPriceExVat,
    String? priceUnitLabel,
  }) async {
    await (_db.update(_db.articles)..where((a) => a.id.equals(id))).write(
      ArticlesCompanion(
        unitPriceExVat: Value(unitPriceExVat),
        priceUnitLabel: Value(canonicalPriceUnitSuffix(priceUnitLabel)),
        updatedAt: Value(DateTime.now()),
      ),
    );
    final sync = cloud;
    if (sync == null) return;
    final saved = await getById(id);
    if (saved == null) return;
    await sync.pushArticle(saved);
    final verify = await getById(id);
    if (verify?.unitPriceExVat == null) {
      throw StateError(StringsSv.priceNotSavedLocally);
    }
  }

  Future<void> applyPiecesPerPallet(
    String id, {
    required int piecesPerPallet,
    InventoryUnit? unit,
  }) async {
    await (_db.update(_db.articles)..where((a) => a.id.equals(id))).write(
      ArticlesCompanion(
        piecesPerPallet: Value(piecesPerPallet),
        unit: unit == null ? const Value.absent() : Value(unit.storageKey),
        updatedAt: Value(DateTime.now()),
      ),
    );
    final sync = cloud;
    if (sync == null) return;
    final saved = await getById(id);
    if (saved != null) await sync.pushArticle(saved);
  }

  Future<void> setManualOrder(String id, bool value) async {
    await (_db.update(_db.articles)..where((a) => a.id.equals(id))).write(
      ArticlesCompanion(
        manualOrder: Value(value),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await _pushArticle(id);
  }

  /// Sparar nytt mål för artikeln, t.ex. när målet ändras direkt i listan.
  Future<void> setTarget(String id, double value) async {
    await (_db.update(_db.articles)..where((a) => a.id.equals(id))).write(
      ArticlesCompanion(
        targetQuantity: Value(value),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await _pushArticle(id);
  }

  /// Sparar artikelns anteckning, t.ex. när hyllplatsen ändras i listan.
  Future<void> setNotes(String id, String? notes) async {
    await (_db.update(_db.articles)..where((a) => a.id.equals(id))).write(
      ArticlesCompanion(
        notes: Value(notes),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await _pushArticle(id);
  }

  Future<void> markOrdered(String id, {required String orderedBy}) async {
    final now = DateTime.now();
    await (_db.update(_db.articles)..where((a) => a.id.equals(id))).write(
      ArticlesCompanion(
        orderedAt: Value(now),
        orderedBy: Value(orderedBy),
        manualOrder: const Value(false),
        updatedAt: Value(now),
      ),
    );
    await _pushArticle(id);
  }

  Future<void> updateSortOrders(List<String> articleIdsInOrder) async {
    final now = DateTime.now();
    final changed = <Article>[];
    for (var i = 0; i < articleIdsInOrder.length; i++) {
      final id = articleIdsInOrder[i];
      await (_db.update(_db.articles)..where((a) => a.id.equals(id))).write(
        ArticlesCompanion(
          sortOrder: Value(i * 10),
          updatedAt: Value(now),
        ),
      );
      final saved = await getById(id);
      if (saved != null) changed.add(saved);
    }
    await cloud?.pushArticles(changed);
  }

  Future<void> _pushArticle(String id) async {
    final sync = cloud;
    if (sync == null) return;
    final saved = await getById(id);
    if (saved != null) await sync.pushArticle(saved);
  }

  /// Räknade antal per artikel från alla avslutade inventeringar, äldst först.
  ///
  /// Ett anrop för hela katalogen i stället för ett per artikel, så
  /// förbrukningsprognosen kan räknas för hela listan på en gång.
  Future<Map<String, List<ArticleCountSnapshot>>> countHistories() async {
    final sessions = await (_db.select(_db.inventorySessions)
          ..where((s) => s.completedAt.isNotNull()))
        .get();
    final completedAt = {
      for (final session in sessions) session.id: session.completedAt!,
    };
    final lines = await _db.select(_db.inventoryLines).get();
    final result = <String, List<ArticleCountSnapshot>>{};
    for (final line in lines) {
      final at = completedAt[line.sessionId];
      if (at == null) continue;
      result.putIfAbsent(line.articleId, () => <ArticleCountSnapshot>[]).add(
            ArticleCountSnapshot(
              countedAt: at,
              quantity: line.countedQuantity,
            ),
          );
    }
    for (final list in result.values) {
      list.sort((a, b) => a.countedAt.compareTo(b.countedAt));
    }
    return result;
  }

  Future<List<ArticleCountSnapshot>> countHistory(String articleId) async {
    final lines = await (_db.select(_db.inventoryLines)
          ..where((l) => l.articleId.equals(articleId)))
        .get();
    if (lines.isEmpty) return const [];
    final sessionIds = lines.map((l) => l.sessionId).toSet();
    final sessions = await (_db.select(_db.inventorySessions)
          ..where((s) => s.id.isIn(sessionIds.toList())))
        .get();
    final sessionById = {for (final s in sessions) s.id: s};
    final history = <ArticleCountSnapshot>[];
    for (final line in lines) {
      final session = sessionById[line.sessionId];
      if (session == null || session.completedAt == null) continue;
      history.add(
        ArticleCountSnapshot(
          countedAt: session.completedAt!,
          quantity: line.countedQuantity,
        ),
      );
    }
    history.sort((a, b) => b.countedAt.compareTo(a.countedAt));
    return history;
  }

  Future<int> importRows(
    List<CatalogImportRow> rows, {
    bool replaceExistingBySku = true,
  }) async {
    final ids = <String>[];
    await _db.transaction(() async {
      for (final row in rows) {
        String? existingId;
        if (replaceExistingBySku) {
          final existing = await (_db.select(_db.articles)
                ..where(
                  (a) =>
                      a.supplier.equals(row.supplier.storageKey) &
                      a.sku.equals(row.sku.trim()),
                ))
              .getSingleOrNull();
          existingId = existing?.id;
        }
        final companion = row.toCompanion(existingId: existingId);
        await upsert(companion, backup: false);
        ids.add(companion.id.value);
      }
    });
    final sync = cloud;
    if (sync != null && ids.isNotEmpty) {
      final saved = await (_db.select(_db.articles)
            ..where((a) => a.id.isIn(ids)))
          .get();
      await sync.pushArticles(saved);
    }
    return ids.length;
  }

  Future<void> seedFromAssetsIfEmpty() async {
    final n = await _db.articleCount();
    if (n > 0) return;
    final json = await rootBundle.loadString('assets/seed_catalog.json');
    final result = parseCatalogJson(json);
    if (result.rows.isEmpty) return;
    await importRows(result.rows, replaceExistingBySku: false);
  }
}
