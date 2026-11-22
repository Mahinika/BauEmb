import 'dart:convert';

import 'package:drift/drift.dart';

import '../database/database.dart';
import '../sync/cloud_doc_mapping.dart';

/// Prefix för papperskorgsposter i `syncMeta`.
const trashPrefix = 'trash:article:';

/// Hur många borttagna artiklar papperskorgen behåller.
const trashCapacity = 50;

/// Hur länge en borttagen artikel går att återställa.
const trashMaxAge = Duration(days: 30);

String trashKey(String articleId) => '$trashPrefix$articleId';

/// En artikel som tagits bort men går att återställa.
class TrashEntry {
  const TrashEntry({required this.article, required this.deletedAt});

  final Article article;
  final DateTime deletedAt;

  String get metaKey => trashKey(article.id);
}

/// Artikeln som JSON, med datum som ISO-strängar så att `jsonEncode` fungerar.
///
/// Nyckelnamnen är samma som i Firestore-dokumentet, så `articleFromMap` kan
/// läsa tillbaka posten och ett nytt fält bara behöver läggas till där.
Map<String, Object?> trashEntryToJson(TrashEntry entry) {
  final article = entry.article;
  return {
    ...articleToMap(article),
    'id': article.id,
    'updatedAt': article.updatedAt.toIso8601String(),
    'orderedAt': article.orderedAt?.toIso8601String(),
    'deletedAt': entry.deletedAt.toIso8601String(),
  };
}

/// Null när posten är trasig, så en dålig rad aldrig kraschar papperskorgen.
TrashEntry? trashEntryFromJson(String value) {
  Object? decoded;
  try {
    decoded = jsonDecode(value);
  } catch (_) {
    return null;
  }
  if (decoded is! Map) return null;

  final data = Map<String, dynamic>.from(decoded);
  final id = data['id'];
  final deletedAt = _dateOrNull(data['deletedAt']);
  if (id is! String || deletedAt == null) return null;

  final article = articleFromMap(id, {
    ...data,
    'updatedAt': _dateOrNull(data['updatedAt']),
    'orderedAt': _dateOrNull(data['orderedAt']),
  });
  if (article == null) return null;
  return TrashEntry(article: article, deletedAt: deletedAt);
}

DateTime? _dateOrNull(Object? value) {
  if (value is String) return DateTime.tryParse(value);
  if (value is DateTime) return value;
  return null;
}

/// Papperskorg för borttagna artiklar, lagrad i `syncMeta`.
///
/// Ligger lokalt: den fungerar utan uppkoppling, överlever omstart och kräver
/// ingen schemaändring. Servern har redan en tombstone för artikeln, så en
/// återställd artikel vinner över raderingen nästa gång den synkas.
class TrashStore {
  TrashStore(this.db);

  final AppDatabase db;

  /// Nyast raderad först. Rensar samtidigt poster som är äldre än
  /// [trashMaxAge], så papperskorgen sköter sig själv.
  Future<List<TrashEntry>> list() async {
    await purgeOld();
    return _loadAll();
  }

  /// En enskild post, för ångra-flödet direkt efter en radering.
  Future<TrashEntry?> entryFor(String articleId) async {
    final raw = await db.meta(trashKey(articleId));
    if (raw == null) return null;
    return trashEntryFromJson(raw);
  }

  /// Tar bort poster som legat längre än [trashMaxAge]. Returnerar antalet.
  Future<int> purgeOld({DateTime? now}) async {
    final cutoff = (now ?? DateTime.now()).subtract(trashMaxAge);
    var removed = 0;
    for (final entry in await _loadAll()) {
      if (!entry.deletedAt.isBefore(cutoff)) continue;
      await remove(entry.article.id);
      removed++;
    }
    return removed;
  }

  Future<List<TrashEntry>> _loadAll() async {
    final rows = await (db.select(db.syncMeta)
          ..where((t) => t.key.like('$trashPrefix%')))
        .get();
    final entries = <TrashEntry>[];
    for (final row in rows) {
      final entry = trashEntryFromJson(row.value);
      if (entry != null) entries.add(entry);
    }
    entries.sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
    return entries;
  }

  /// Sparar artikeln strax innan den raderas.
  Future<void> save(Article article, {DateTime? now}) async {
    final entry = TrashEntry(
      article: article,
      deletedAt: now ?? DateTime.now(),
    );
    await db.setMeta(entry.metaKey, jsonEncode(trashEntryToJson(entry)));
    await _prune();
  }

  Future<void> remove(String articleId) async {
    await (db.delete(db.syncMeta)
          ..where((t) => t.key.equals(trashKey(articleId))))
        .go();
  }

  Future<void> clear() async {
    await (db.delete(db.syncMeta)
          ..where((t) => t.key.like('$trashPrefix%')))
        .go();
  }

  /// Behåller de [trashCapacity] senast borttagna artiklarna.
  Future<void> _prune() async {
    final entries = await _loadAll();
    if (entries.length <= trashCapacity) return;
    for (final entry in entries.skip(trashCapacity)) {
      await remove(entry.article.id);
    }
  }
}
