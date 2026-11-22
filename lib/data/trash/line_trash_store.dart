import 'dart:convert';

import 'package:drift/drift.dart';

import '../database/database.dart';
import 'trash_store.dart' show trashCapacity, trashMaxAge;

/// Prefix för borttagna räkningar i `syncMeta`.
const lineTrashPrefix = 'trash:line:';

String lineTrashKey(String sessionId, String articleId) =>
    '$lineTrashPrefix${sessionId}_$articleId';

/// En räkning som tagits bort men går att återställa.
class TrashedLine {
  const TrashedLine({
    required this.sessionId,
    required this.articleId,
    required this.articleName,
    required this.quantity,
    required this.unit,
    required this.deletedAt,
  });

  final String sessionId;
  final String articleId;

  /// Namnet sparas med, så posten går att visa även om artikeln bytt namn.
  final String articleName;
  final double quantity;

  /// Artikelns enhet (`InventoryUnit.storageKey`), så antalet visas rätt.
  final String unit;
  final DateTime deletedAt;

  String get metaKey => lineTrashKey(sessionId, articleId);
}

Map<String, Object?> trashedLineToJson(TrashedLine line) => {
      'sessionId': line.sessionId,
      'articleId': line.articleId,
      'articleName': line.articleName,
      'quantity': line.quantity,
      'unit': line.unit,
      'deletedAt': line.deletedAt.toIso8601String(),
    };

/// Null när posten är trasig, så en dålig rad aldrig kraschar papperskorgen.
TrashedLine? trashedLineFromJson(String value) {
  Object? decoded;
  try {
    decoded = jsonDecode(value);
  } catch (_) {
    return null;
  }
  if (decoded is! Map) return null;

  final data = Map<String, dynamic>.from(decoded);
  final sessionId = data['sessionId'];
  final articleId = data['articleId'];
  final quantity = data['quantity'];
  final deletedAt = data['deletedAt'];
  if (sessionId is! String ||
      articleId is! String ||
      quantity is! num ||
      deletedAt is! String) {
    return null;
  }
  final parsed = DateTime.tryParse(deletedAt);
  if (parsed == null) return null;
  final name = data['articleName'];
  final unit = data['unit'];
  return TrashedLine(
    sessionId: sessionId,
    articleId: articleId,
    articleName: name is String ? name : articleId,
    quantity: quantity.toDouble(),
    unit: unit is String ? unit : 'piece',
    deletedAt: parsed,
  );
}

/// Papperskorg för borttagna räkningar, lagrad i `syncMeta`.
///
/// Samma regler som artikelpapperskorgen: 30 dagar och de 50 senaste. En
/// återställd räkning skrivs med `upsertLine`, som sätter `updatedAt = nu` och
/// därmed vinner över serverns tombstone.
class LineTrashStore {
  LineTrashStore(this.db);

  final AppDatabase db;

  /// Nyast borttagen först. Rensar samtidigt poster äldre än [trashMaxAge].
  Future<List<TrashedLine>> list() async {
    await purgeOld();
    return _loadAll();
  }

  Future<TrashedLine?> entryFor({
    required String sessionId,
    required String articleId,
  }) async {
    final raw = await db.meta(lineTrashKey(sessionId, articleId));
    if (raw == null) return null;
    return trashedLineFromJson(raw);
  }

  Future<void> save(TrashedLine line) async {
    await db.setMeta(line.metaKey, jsonEncode(trashedLineToJson(line)));
    await _prune();
  }

  Future<void> remove({
    required String sessionId,
    required String articleId,
  }) async {
    await (db.delete(db.syncMeta)
          ..where((t) => t.key.equals(lineTrashKey(sessionId, articleId))))
        .go();
  }

  Future<void> clear() async {
    await (db.delete(db.syncMeta)
          ..where((t) => t.key.like('$lineTrashPrefix%')))
        .go();
  }

  /// Tar bort poster som legat längre än [trashMaxAge]. Returnerar antalet.
  Future<int> purgeOld({DateTime? now}) async {
    final cutoff = (now ?? DateTime.now()).subtract(trashMaxAge);
    var removed = 0;
    for (final line in await _loadAll()) {
      if (!line.deletedAt.isBefore(cutoff)) continue;
      await remove(sessionId: line.sessionId, articleId: line.articleId);
      removed++;
    }
    return removed;
  }

  Future<List<TrashedLine>> _loadAll() async {
    final rows = await (db.select(db.syncMeta)
          ..where((t) => t.key.like('$lineTrashPrefix%')))
        .get();
    final lines = <TrashedLine>[];
    for (final row in rows) {
      final line = trashedLineFromJson(row.value);
      if (line != null) lines.add(line);
    }
    lines.sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
    return lines;
  }

  /// Behåller de [trashCapacity] senast borttagna räkningarna.
  Future<void> _prune() async {
    final lines = await _loadAll();
    if (lines.length <= trashCapacity) return;
    for (final line in lines.skip(trashCapacity)) {
      await remove(sessionId: line.sessionId, articleId: line.articleId);
    }
  }
}
