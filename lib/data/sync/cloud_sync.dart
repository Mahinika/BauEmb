import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../../strings_sv.dart';
import '../database/database.dart';
import 'merge_choice.dart';

const firestoreDatabaseId = 'bauemb';

class CloudSyncException implements Exception {
  CloudSyncException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PullResult {
  const PullResult({required this.remoteWasEmpty});

  final bool remoteWasEmpty;
}

class CloudSync {
  CloudSync({
    required this.teamId,
    required this.uid,
    required this.firestore,
    required this.notice,
  });

  final String teamId;
  final String uid;
  final ValueNotifier<String?> notice;
  final FirebaseFirestore firestore;

  DocumentReference<Map<String, dynamic>> get _teamRoot =>
      firestore.collection('teams').doc(teamId);

  CollectionReference<Map<String, dynamic>> get _articles =>
      _teamRoot.collection('articles');

  CollectionReference<Map<String, dynamic>> get _sessions =>
      _teamRoot.collection('sessions');

  CollectionReference<Map<String, dynamic>> get _lines =>
      _teamRoot.collection('lines');

  CollectionReference<Map<String, dynamic>> get _tombstones =>
      _teamRoot.collection('tombstones');

  CollectionReference<Map<String, dynamic>> get _lineTombstones =>
      _teamRoot.collection('lineTombstones');

  void _setNotice(String? message) {
    if (notice.value == message) return;
    notice.value = message;
  }

  Future<PullResult> pullAndMerge(AppDatabase db) async {
    await _claimDevice(db);
    try {
      final remoteWasEmpty = await _mergeFromServer(db);
      _setNotice(null);
      return PullResult(remoteWasEmpty: remoteWasEmpty);
    } catch (e) {
      if (await _localEmpty(db)) {
        throw CloudSyncException(StringsSv.syncRestoreFailed);
      }
      try {
        await pushAllStrict(db);
        _setNotice(null);
      } catch (_) {
        _setNotice(StringsSv.syncOffline);
      }
      return const PullResult(remoteWasEmpty: false);
    }
  }

  Future<void> pushArticle(Article article) {
    return _bestEffort(() => _commit([
          (batch) => batch.set(_articles.doc(article.id), _articleMap(article)),
        ]));
  }

  Future<void> pushArticles(List<Article> articles) {
    if (articles.isEmpty) return Future.value();
    return _bestEffort(() => _commit([
          for (final article in articles)
            (batch) => batch.set(_articles.doc(article.id), _articleMap(article)),
        ]));
  }

  Future<void> pushSession(InventorySession session) {
    return _bestEffort(() => _commit([
          (batch) => batch.set(_sessions.doc(session.id), _sessionMap(session)),
        ]));
  }

  Future<void> pushLine(InventoryLine line) {
    return _bestEffort(() => _commit([
          (batch) => batch.set(_lines.doc(_lineId(line)), _lineMap(line)),
        ]));
  }

  Future<void> deleteSession(String sessionId) {
    return _deleteRemote(
      operations: [
        (batch) => batch.delete(_sessions.doc(sessionId)),
      ],
    );
  }

  Future<void> deleteLine({
    required String sessionId,
    required String articleId,
  }) {
    final lineId = '${sessionId}_$articleId';
    return _deleteRemote(
      operations: [
        (batch) => batch.set(_lineTombstones.doc(lineId), {
          'kind': 'line',
          'deletedAt': DateTime.now(),
        }),
        (batch) => batch.delete(_lines.doc(lineId)),
      ],
    );
  }

  Future<void> deleteArticle(String id) async {
    await _deleteRemote(
      operations: [
        (batch) => batch.set(_tombstones.doc(id), {
          'kind': 'article',
          'deletedAt': DateTime.now(),
        }),
        (batch) => batch.delete(_articles.doc(id)),
      ],
    );
  }

  Future<void> _deleteRemote({
    required List<void Function(WriteBatch batch)> operations,
  }) async {
    try {
      await _commit(operations).timeout(const Duration(seconds: 20));
      _setNotice(null);
    } on TimeoutException {
      _setNotice(StringsSv.syncPending);
    } on FirebaseException catch (e) {
      if (_isTransient(e)) {
        _setNotice(StringsSv.syncPending);
        return;
      }
      _setNotice(StringsSv.syncSaveFailed);
      throw CloudSyncException(StringsSv.syncSaveFailed);
    }
  }

  /// Uploads the phone's copy and waits until the server accepts it.
  Future<void> pushAllStrict(AppDatabase db) async {
    final articles = await db.select(db.articles).get();
    final sessions = await db.select(db.inventorySessions).get();
    final lines = await db.select(db.inventoryLines).get();
    try {
      await _commit([
        for (final article in articles)
          (batch) => batch.set(_articles.doc(article.id), _articleMap(article)),
        for (final session in sessions)
          (batch) => batch.set(_sessions.doc(session.id), _sessionMap(session)),
        for (final line in lines)
          (batch) => batch.set(_lines.doc(_lineId(line)), _lineMap(line)),
      ]).timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw CloudSyncException(StringsSv.syncBeforeSignOutFailed);
    } on FirebaseException {
      throw CloudSyncException(StringsSv.syncBeforeSignOutFailed);
    }
  }

  Future<void> _claimDevice(AppDatabase db) async {
    final lastTeamId = await db.meta('teamId');
    if (lastTeamId != null && lastTeamId != teamId) {
      await db.clearUserData();
    }
    await db.setMeta('teamId', teamId);
    await db.setMeta('uid', uid);
  }

  Future<bool> _localEmpty(AppDatabase db) async {
    if (await db.articleCount() > 0) return false;
    final session = await db.select(db.inventorySessions).get();
    return session.isEmpty;
  }

  Future<bool> _mergeFromServer(AppDatabase db) async {
    final remoteArticles = await _articles.get();
    final remoteSessions = await _sessions.get();
    final remoteLines = await _lines.get();
    final remoteTombstones = await _tombstones.get();
    final remoteLineTombstones = await _lineTombstones.get();
    final remoteWasEmpty = remoteArticles.docs.isEmpty &&
        remoteSessions.docs.isEmpty &&
        remoteLines.docs.isEmpty &&
        remoteTombstones.docs.isEmpty &&
        remoteLineTombstones.docs.isEmpty;

    final deletedAt = <String, DateTime>{};
    for (final doc in remoteTombstones.docs) {
      final time = _time(doc.data()['deletedAt']);
      if (time != null) deletedAt[doc.id] = time;
    }

    final localArticles = {
      for (final row in await db.select(db.articles).get()) row.id: row,
    };
    final remoteArticleRows = <String, Article>{};
    for (final doc in remoteArticles.docs) {
      final row = _articleFromDoc(doc);
      if (row != null) remoteArticleRows[row.id] = row;
    }
    await _mergeArticles(db, localArticles, remoteArticleRows, deletedAt);

    final localSessions = {
      for (final row in await db.select(db.inventorySessions).get()) row.id: row,
    };
    final remoteSessionRows = <String, InventorySession>{};
    for (final doc in remoteSessions.docs) {
      final row = _sessionFromDoc(doc);
      if (row != null) remoteSessionRows[row.id] = row;
    }
    await _mergeSessions(db, localSessions, remoteSessionRows);

    final lineDeletedAt = <String, DateTime>{};
    for (final doc in remoteLineTombstones.docs) {
      final time = _time(doc.data()['deletedAt']);
      if (time != null) lineDeletedAt[doc.id] = time;
    }
    final localLines = {
      for (final row in await db.select(db.inventoryLines).get())
        _lineId(row): row,
    };
    final remoteLineRows = <String, InventoryLine>{};
    for (final doc in remoteLines.docs) {
      final row = _lineFromDoc(doc);
      if (row != null) remoteLineRows[_lineId(row)] = row;
    }
    await _mergeLines(db, localLines, remoteLineRows, lineDeletedAt);
    return remoteWasEmpty;
  }

  Future<void> _mergeArticles(
    AppDatabase db,
    Map<String, Article> local,
    Map<String, Article> remote,
    Map<String, DateTime> deletedAt,
  ) async {
    final ids = {...local.keys, ...remote.keys, ...deletedAt.keys};
    final toPush = <Article>[];
    for (final id in ids) {
      switch (chooseMerge(
        localUpdatedAt: local[id]?.updatedAt,
        remoteUpdatedAt: remote[id]?.updatedAt,
        deletedAt: deletedAt[id],
      )) {
        case MergeChoice.takeRemote:
          var merged = remote[id]!;
          final localRow = local[id];
          if (localRow != null) {
            if (localRow.unitPriceExVat != null &&
                merged.unitPriceExVat == null) {
              merged = merged.copyWith(
                unitPriceExVat: Value(localRow.unitPriceExVat),
                priceUnitLabel: Value(localRow.priceUnitLabel),
              );
            }
            if (localRow.orderedAt != null && merged.orderedAt == null) {
              merged = merged.copyWith(
                orderedAt: Value(localRow.orderedAt),
                orderedBy: Value(localRow.orderedBy),
              );
            }
          }
          await db.into(db.articles).insertOnConflictUpdate(
                merged.toCompanion(false),
              );
        case MergeChoice.pushLocal:
          final row = local[id];
          if (row != null) toPush.add(row);
        case MergeChoice.deleteLocal:
          await (db.delete(db.articles)..where((a) => a.id.equals(id))).go();
        case MergeChoice.unchanged:
          break;
      }
    }
    if (toPush.isNotEmpty) await pushArticles(toPush);
  }

  Future<void> _mergeSessions(
    AppDatabase db,
    Map<String, InventorySession> local,
    Map<String, InventorySession> remote,
  ) async {
    final ids = {...local.keys, ...remote.keys};
    final toPush = <InventorySession>[];
    for (final id in ids) {
      switch (chooseMerge(
        localUpdatedAt: local[id]?.updatedAt,
        remoteUpdatedAt: remote[id]?.updatedAt,
        deletedAt: null,
      )) {
        case MergeChoice.takeRemote:
          await db.into(db.inventorySessions).insertOnConflictUpdate(
                remote[id]!.toCompanion(false),
              );
        case MergeChoice.pushLocal:
          final row = local[id];
          if (row != null) toPush.add(row);
        case MergeChoice.deleteLocal:
          break;
        case MergeChoice.unchanged:
          break;
      }
    }
    if (toPush.isEmpty) return;
    await _bestEffort(() => _commit([
          for (final session in toPush)
            (batch) => batch.set(_sessions.doc(session.id), _sessionMap(session)),
        ]));
  }

  Future<void> _mergeLines(
    AppDatabase db,
    Map<String, InventoryLine> local,
    Map<String, InventoryLine> remote,
    Map<String, DateTime> deletedAt,
  ) async {
    final ids = {...local.keys, ...remote.keys, ...deletedAt.keys};
    final toPush = <InventoryLine>[];
    for (final id in ids) {
      switch (chooseMerge(
        localUpdatedAt: local[id]?.updatedAt,
        remoteUpdatedAt: remote[id]?.updatedAt,
        deletedAt: deletedAt[id],
      )) {
        case MergeChoice.takeRemote:
          await db.into(db.inventoryLines).insertOnConflictUpdate(
                remote[id]!.toCompanion(false),
              );
        case MergeChoice.pushLocal:
          final row = local[id];
          if (row != null) toPush.add(row);
        case MergeChoice.deleteLocal:
          final row = local[id];
          if (row != null) {
            await (db.delete(db.inventoryLines)
                  ..where((l) => l.sessionId.equals(row.sessionId))
                  ..where((l) => l.articleId.equals(row.articleId)))
                .go();
          }
        case MergeChoice.unchanged:
          break;
      }
    }
    if (toPush.isEmpty) return;
    await _bestEffort(() => _commit([
          for (final line in toPush)
            (batch) => batch.set(_lines.doc(_lineId(line)), _lineMap(line)),
        ]));
  }

  Future<void> _bestEffort(Future<void> Function() write) async {
    try {
      await write().timeout(const Duration(seconds: 12));
      _setNotice(null);
    } on TimeoutException {
      _setNotice(StringsSv.syncPending);
    } on FirebaseException catch (e) {
      _setNotice(_isTransient(e) ? StringsSv.syncPending : StringsSv.syncSaveFailed);
    }
  }

  bool _isTransient(FirebaseException e) {
    return e.code == 'unavailable' ||
        e.code == 'network-request-failed' ||
        e.code == 'deadline-exceeded' ||
        e.code == 'aborted';
  }

  Future<void> _commit(
    List<void Function(WriteBatch batch)> operations,
  ) async {
    if (operations.isEmpty) return;
    const chunk = 400;
    for (var i = 0; i < operations.length; i += chunk) {
      final batch = firestore.batch();
      final end = i + chunk < operations.length ? i + chunk : operations.length;
      for (var j = i; j < end; j++) {
        operations[j](batch);
      }
      await batch.commit();
    }
  }

  Map<String, Object?> _articleMap(Article article) {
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

  Map<String, Object?> _sessionMap(InventorySession session) {
    return {
      'startedAt': session.startedAt,
      'completedAt': session.completedAt,
      'note': session.note,
      'startedBy': session.startedBy,
      'completedBy': session.completedBy,
      'updatedAt': session.updatedAt,
    };
  }

  Map<String, Object?> _lineMap(InventoryLine line) {
    return {
      'sessionId': line.sessionId,
      'articleId': line.articleId,
      'countedQuantity': line.countedQuantity,
      'countedBy': line.countedBy,
      'updatedAt': line.updatedAt,
    };
  }

  String _lineId(InventoryLine line) => '${line.sessionId}_${line.articleId}';

  Article? _articleFromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final updatedAt = _time(data['updatedAt']);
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
      id: doc.id,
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
      orderedAt: _time(data['orderedAt']),
      orderedBy: data['orderedBy'] as String?,
      updatedAt: updatedAt,
    );
  }

  InventorySession? _sessionFromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final startedAt = _time(data['startedAt']);
    final updatedAt = _time(data['updatedAt']);
    if (startedAt == null || updatedAt == null) return null;
    return InventorySession(
      id: doc.id,
      startedAt: startedAt,
      completedAt: _time(data['completedAt']),
      note: data['note'] as String?,
      startedBy: data['startedBy'] as String?,
      completedBy: data['completedBy'] as String?,
      updatedAt: updatedAt,
    );
  }

  InventoryLine? _lineFromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final sessionId = data['sessionId'];
    final articleId = data['articleId'];
    final counted = data['countedQuantity'];
    final updatedAt = _time(data['updatedAt']);
    if (sessionId is! String ||
        articleId is! String ||
        counted is! num ||
        updatedAt == null) {
      return null;
    }
    return InventoryLine(
      sessionId: sessionId,
      articleId: articleId,
      countedQuantity: counted.toDouble(),
      countedBy: data['countedBy'] as String?,
      updatedAt: updatedAt,
    );
  }

  final List<StreamSubscription<QuerySnapshot<Map<String, dynamic>>>> _listeners =
      [];

  void startRealtimeSync(AppDatabase db) {
    stopRealtimeSync();
    Future<void> mergeSnap(
      Future<void> Function(AppDatabase db) merge,
    ) async {
      try {
        await merge(db);
        await db.setMeta('lastSyncedAt', DateTime.now().toIso8601String());
        _setNotice(null);
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Realtime sync merge failed: $e');
        }
      }
    }

    _listeners.add(
      _articles.snapshots().listen((snap) async {
        final remoteRows = <String, Article>{};
        for (final doc in snap.docs) {
          final row = _articleFromDoc(doc);
          if (row != null) remoteRows[row.id] = row;
        }
        final tombSnap = await _tombstones.get();
        final deletedAt = <String, DateTime>{};
        for (final doc in tombSnap.docs) {
          final time = _time(doc.data()['deletedAt']);
          if (time != null) deletedAt[doc.id] = time;
        }
        final local = {
          for (final row in await db.select(db.articles).get()) row.id: row,
        };
        await _mergeArticles(db, local, remoteRows, deletedAt);
      }),
    );
    _listeners.add(
      _sessions.snapshots().listen((snap) async {
        final remoteRows = <String, InventorySession>{};
        for (final doc in snap.docs) {
          final row = _sessionFromDoc(doc);
          if (row != null) remoteRows[row.id] = row;
        }
        final local = {
          for (final row in await db.select(db.inventorySessions).get())
            row.id: row,
        };
        await _mergeSessions(db, local, remoteRows);
      }),
    );
    _listeners.add(
      _lines.snapshots().listen((snap) async {
        final remoteRows = <String, InventoryLine>{};
        for (final doc in snap.docs) {
          final row = _lineFromDoc(doc);
          if (row != null) remoteRows[_lineId(row)] = row;
        }
        final lineTombSnap = await _lineTombstones.get();
        final deletedAt = <String, DateTime>{};
        for (final doc in lineTombSnap.docs) {
          final time = _time(doc.data()['deletedAt']);
          if (time != null) deletedAt[doc.id] = time;
        }
        final local = {
          for (final row in await db.select(db.inventoryLines).get())
            _lineId(row): row,
        };
        await _mergeLines(db, local, remoteRows, deletedAt);
      }),
    );
    // Touch lastSyncedAt once listeners are attached.
    mergeSnap((_) async {});
  }

  void stopRealtimeSync() {
    for (final sub in _listeners) {
      sub.cancel();
    }
    _listeners.clear();
  }

  DateTime? _time(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
