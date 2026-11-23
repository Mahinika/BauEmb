import 'package:cloud_firestore/cloud_firestore.dart';

import '../database/database.dart';

/// Pure translation between local drift rows and the Firestore document shape
/// defined in `firestore.rules`.
///
/// Kept free of Firestore queries so the round trip can be unit-tested without
/// an emulator (see `test/cloud_doc_mapping_test.dart`). Any field added to one
/// side must be added to the other *and* to `isValidArticle` /
/// `isValidSession` / `isValidLine` in `firestore.rules`.

String lineDocIdFor(String sessionId, String articleId) =>
    '${sessionId}_$articleId';

String lineDocId(InventoryLine line) =>
    lineDocIdFor(line.sessionId, line.articleId);

DateTime? timestampToDateTime(Object? value) {
  // Firestores `toDate()` ger lokal tid. Vi håller oss till UTC så att
  // jämförelser (och DateTime ==) inte beror på telefonens tidszon.
  if (value is Timestamp) {
    return DateTime.fromMillisecondsSinceEpoch(
      value.millisecondsSinceEpoch,
      isUtc: true,
    );
  }
  if (value is DateTime) return value.toUtc();
  return null;
}

Map<String, Object?> articleToMap(Article article) {
  return {
    'supplier': article.supplier,
    'sku': article.sku,
    'name': article.name,
    'productUrl': article.productUrl,
    'unit': article.unit,
    'piecesPerPallet': article.piecesPerPallet,
    'unitPriceExVat': article.unitPriceExVat,
    'priceUnitLabel': article.priceUnitLabel,
    'targetQuantity': article.targetQuantity,
    'sortOrder': article.sortOrder,
    'notes': article.notes,
    'manualOrder': article.manualOrder,
    'orderedAt': article.orderedAt,
    'orderedBy': article.orderedBy,
    'updatedAt': article.updatedAt,
  };
}

/// Null when required fields are missing or unreadable, so a malformed remote
/// document is skipped instead of crashing the merge.
Article? articleFromMap(String id, Map<String, dynamic> data) {
  final updatedAt = timestampToDateTime(data['updatedAt']);
  final supplier = data['supplier'];
  final sku = data['sku'];
  final name = data['name'];
  final unit = data['unit'];
  final target = data['targetQuantity'];
  final sort = data['sortOrder'];
  if (updatedAt == null ||
      supplier is! String ||
      sku is! String ||
      name is! String ||
      unit is! String ||
      target is! num ||
      sort is! num) {
    return null;
  }
  final ppp = data['piecesPerPallet'];
  final price = data['unitPriceExVat'];
  final priceLabel = data['priceUnitLabel'];
  return Article(
    id: id,
    supplier: supplier,
    sku: sku,
    name: name,
    productUrl: data['productUrl'] as String?,
    unit: unit,
    piecesPerPallet: ppp is num ? ppp.toInt() : null,
    unitPriceExVat: price is num ? price.toDouble() : null,
    priceUnitLabel: priceLabel is String ? priceLabel : null,
    targetQuantity: target.toDouble(),
    sortOrder: sort.toInt(),
    notes: data['notes'] as String?,
    manualOrder: data['manualOrder'] == true,
    orderedAt: timestampToDateTime(data['orderedAt']),
    orderedBy: data['orderedBy'] as String?,
    updatedAt: updatedAt,
  );
}

Map<String, Object?> sessionToMap(InventorySession session) {
  return {
    'startedAt': session.startedAt,
    'completedAt': session.completedAt,
    'note': session.note,
    'startedBy': session.startedBy,
    'completedBy': session.completedBy,
    'updatedAt': session.updatedAt,
  };
}

InventorySession? sessionFromMap(String id, Map<String, dynamic> data) {
  final startedAt = timestampToDateTime(data['startedAt']);
  final updatedAt = timestampToDateTime(data['updatedAt']);
  if (startedAt == null || updatedAt == null) return null;
  return InventorySession(
    id: id,
    startedAt: startedAt,
    completedAt: timestampToDateTime(data['completedAt']),
    note: data['note'] as String?,
    startedBy: data['startedBy'] as String?,
    completedBy: data['completedBy'] as String?,
    updatedAt: updatedAt,
  );
}

Map<String, Object?> lineToMap(InventoryLine line) {
  return {
    'sessionId': line.sessionId,
    'articleId': line.articleId,
    'countedQuantity': line.countedQuantity,
    'countedBy': line.countedBy,
    'updatedAt': line.updatedAt,
  };
}

InventoryLine? lineFromMap(String id, Map<String, dynamic> data) {
  final sessionId = data['sessionId'];
  final articleId = data['articleId'];
  final counted = data['countedQuantity'];
  final updatedAt = timestampToDateTime(data['updatedAt']);
  if (sessionId is! String ||
      articleId is! String ||
      counted is! num ||
      updatedAt == null) {
    return null;
  }
  // The document id encodes the pair (see lineDocIdFor); a mismatch means the
  // document was written by something else and must not be trusted.
  if (id != lineDocIdFor(sessionId, articleId)) return null;
  return InventoryLine(
    sessionId: sessionId,
    articleId: articleId,
    countedQuantity: counted.toDouble(),
    countedBy: data['countedBy'] as String?,
    updatedAt: updatedAt,
  );
}
