import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../../strings_sv.dart';
import '../database/database.dart';
import 'cloud_doc_mapping.dart';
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
    } on FirebaseException catch (e) {
      if (!_isTransient(e)) {
        // permission-denied, failed-precondition, invalid-argument: retrying
        // and pushing the phone's copy would never help, and would recreate
        // documents deleted on the server. Surface the real problem instead.
        _setNotice(StringsSv.syncSaveFailed);
        throw CloudSyncException(_permanentMessage(e));
      }
      return _offlineFallback(db);
    } catch (e) {
      if (e is CloudSyncException) rethrow;
      _setNotice(StringsSv.syncSaveFailed);
      throw CloudSyncException(StringsSv.syncSaveFailed);
    }
  }

  /// Reached only for transient network failures: keep working on the local
  /// copy and try to upload it, so nothing counted offline is lost.
  Future<PullResult> _offlineFallback(AppDatabase db) async {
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

  String _permanentMessage(FirebaseException e) {
    if (e.code == 'permission-denied') return StringsSv.syncNoAccess;
    return StringsSv.syncSaveFailed;
  }

  Future<void> pushArticle(Article article) {
    return _bestEffort(() => _commit([
          (batch) => batch.set(_articles.doc(article.id), articleToMap(article)),
        ]));
  }

  Future<void> pushArticles(List<Article> articles) {
    if (articles.isEmpty) return Future.value();
    return _bestEffort(() => _commit([
          for (final article in articles)
            (batch) => batch.set(_articles.doc(article.id), articleToMap(article)),
        ]));
  }

  Future<void> pushSession(InventorySession session) {
    return _bestEffort(() => _commit([
          (batch) => batch.set(_sessions.doc(session.id), sessionToMap(session)),
        ]));
  }

  Future<void> pushLine(InventoryLine line) {
    return _bestEffort(() => _commit([
          (batch) => batch.set(_lines.doc(lineDocId(line)), lineToMap(line)),
        ]));
  }

  Future<void> deleteLine({
    required String sessionId,
    required String articleId,
  }) {
    final lineId = lineDocIdFor(sessionId, articleId);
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
          (batch) => batch.set(_articles.doc(article.id), articleToMap(article)),
        for (final session in sessions)
          (batch) => batch.set(_sessions.doc(session.id), sessionToMap(session)),
        for (final line in lines)
          (batch) => batch.set(_lines.doc(lineDocId(line)), lineToMap(line)),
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
      final time = timestampToDateTime(doc.data()['deletedAt']);
      if (time != null) deletedAt[doc.id] = time;
    }

    final localArticles = {
      for (final row in await db.select(db.articles).get()) row.id: row,
    };
    final remoteArticleRows = <String, Article>{};
    for (final doc in remoteArticles.docs) {
      final row = articleFromMap(doc.id, doc.data());
      if (row != null) remoteArticleRows[row.id] = row;
    }
    await _mergeArticles(db, localArticles, remoteArticleRows, deletedAt);

    final localSessions = {
      for (final row in await db.select(db.inventorySessions).get()) row.id: row,
    };
    final remoteSessionRows = <String, InventorySession>{};
    for (final doc in remoteSessions.docs) {
      final row = sessionFromMap(doc.id, doc.data());
      if (row != null) remoteSessionRows[row.id] = row;
    }
    await _mergeSessions(db, localSessions, remoteSessionRows);

    final lineDeletedAt = <String, DateTime>{};
    for (final doc in remoteLineTombstones.docs) {
      final time = timestampToDateTime(doc.data()['deletedAt']);
      if (time != null) lineDeletedAt[doc.id] = time;
    }
    final localLines = {
      for (final row in await db.select(db.inventoryLines).get())
        lineDocId(row): row,
    };
    final remoteLineRows = <String, InventoryLine>{};
    for (final doc in remoteLines.docs) {
      final row = lineFromMap(doc.id, doc.data());
      if (row != null) remoteLineRows[lineDocId(row)] = row;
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
            (batch) => batch.set(_sessions.doc(session.id), sessionToMap(session)),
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
            (batch) => batch.set(_lines.doc(lineDocId(line)), lineToMap(line)),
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
          final row = articleFromMap(doc.id, doc.data());
          if (row != null) remoteRows[row.id] = row;
        }
        final tombSnap = await _tombstones.get();
        final deletedAt = <String, DateTime>{};
        for (final doc in tombSnap.docs) {
          final time = timestampToDateTime(doc.data()['deletedAt']);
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
          final row = sessionFromMap(doc.id, doc.data());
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
          final row = lineFromMap(doc.id, doc.data());
          if (row != null) remoteRows[lineDocId(row)] = row;
        }
        final lineTombSnap = await _lineTombstones.get();
        final deletedAt = <String, DateTime>{};
        for (final doc in lineTombSnap.docs) {
          final time = timestampToDateTime(doc.data()['deletedAt']);
          if (time != null) deletedAt[doc.id] = time;
        }
        final local = {
          for (final row in await db.select(db.inventoryLines).get())
            lineDocId(row): row,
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
}
