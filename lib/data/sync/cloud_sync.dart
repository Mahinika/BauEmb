import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../../domain/merge_engine.dart';
import '../../domain/pending_delete.dart';
import '../../strings_sv.dart';
import '../database/database.dart';
import 'cloud_doc_mapping.dart';
import 'pending_deletes_store.dart';

const firestoreDatabaseId = 'bauemb';

class CloudSyncException implements Exception {
  CloudSyncException(this.message, {this.code, this.path});

  final String message;

  /// Firestore-koden bakom felet, t.ex. `permission-denied`. Null för fel som
  /// inte kommer från ett serveranrop.
  final String? code;

  /// Samlingen som nekades, t.ex. `teams/<id>/sessionTombstones`, så bandet kan
  /// säga vilken del av lagret reglerna stoppar.
  final String? path;

  bool get isPermissionDenied => code == 'permission-denied';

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
    this.localDb,
  });

  final String teamId;
  final String uid;
  final ValueNotifier<String?> notice;

  /// Antal skrivningar som inte nått servern sedan senaste lyckade synk. Räknas
  /// upp av [_bestEffort], så statusraden kan visa sanningen och erbjuda retry.
  final ValueNotifier<int> failedWrites = ValueNotifier<int>(0);

  /// Sant när servern svarat `permission-denied`, alltså när kontot saknar
  /// medlemskap i lagret. Bandet använder flaggan för att erbjuda en ny
  /// inbjudningskod i stället för att bara visa ett fel.
  final ValueNotifier<bool> accessDenied = ValueNotifier<bool>(false);
  final FirebaseFirestore firestore;

  /// Lokal databas, när CloudSync skapats med en sådan. Behövs för att komma
  /// ihåg raderingar som inte nått servern och för "senast synkad".
  final AppDatabase? localDb;

  PendingDeletesStore _pendingStore(AppDatabase db) => PendingDeletesStore(db);

  /// Sparar att synken gick igenom, så statusen i appen blir sann.
  Future<void> _touchSynced() async {
    final db = localDb;
    if (db == null) return;
    try {
      await db.setMeta('lastSyncedAt', DateTime.now().toIso8601String());
    } catch (e) {
      if (kDebugMode) debugPrint('Could not store lastSyncedAt: $e');
    }
  }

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

  CollectionReference<Map<String, dynamic>> get _sessionTombstones =>
      _teamRoot.collection('sessionTombstones');

  void _setNotice(String? message) {
    if (notice.value == message) return;
    notice.value = message;
  }

  Future<PullResult> pullAndMerge(AppDatabase db) async {
    await _claimDevice(db);
    try {
      final remoteWasEmpty = await _mergeFromServer(db);
      _setNotice(null);
      accessDenied.value = false;
      return PullResult(remoteWasEmpty: remoteWasEmpty);
    } on CloudSyncException catch (e) {
      // Redan märkt med kod och samling: visa exakt vad som nekades.
      _setNotice(e.message);
      accessDenied.value = e.isPermissionDenied;
      rethrow;
    } on FirebaseException catch (e) {
      if (!_isTransient(e)) {
        // permission-denied, failed-precondition, invalid-argument: retrying
        // and pushing the phone's copy would never help, and would recreate
        // documents deleted on the server. Surface the real problem instead.
        final wrapped = CloudSyncException(_permanentMessage(e), code: e.code);
        _setNotice(wrapped.message);
        accessDenied.value = wrapped.isPermissionDenied;
        throw wrapped;
      }
      return _offlineFallback(db);
    } catch (e) {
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

  String _permanentMessage(FirebaseException e, [String? path]) {
    final where = (path == null || path.isEmpty) ? '' : ' ($path)';
    if (e.code == 'permission-denied') return '${StringsSv.syncNoAccess}$where';
    return '${StringsSv.syncSaveFailed} (${e.code})$where';
  }

  /// Läser en samling och märker felet med sökvägen. Utan den blev varje
  /// `permission-denied` samma text, oavsett vilken del av lagret reglerna
  /// stoppade.
  Future<QuerySnapshot<Map<String, dynamic>>> _read(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    try {
      return await collection.get();
    } on FirebaseException catch (e) {
      throw CloudSyncException(
        _permanentMessage(e, collection.path),
        code: e.code,
        path: collection.path,
      );
    }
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

  Future<void> deleteSession(String sessionId) {
    return _deleteRemote(
      pending: PendingDelete(
        kind: sessionDeleteKind,
        id: sessionId,
        deletedAt: DateTime.now(),
      ),
    );
  }

  Future<void> deleteLine({
    required String sessionId,
    required String articleId,
  }) {
    final lineId = lineDocIdFor(sessionId, articleId);
    return _deleteRemote(
      pending: PendingDelete(
        kind: lineDeleteKind,
        id: lineId,
        deletedAt: DateTime.now(),
      ),
    );
  }

  /// Raderar en hel inventering i så få batcher som möjligt: rader, session och
  /// tombstoner. Går det inte fram hamnar sessionen i kön och tas om senare.
  Future<void> deleteSessionWithLines({
    required String sessionId,
    required List<String> articleIds,
  }) async {
    final pending = PendingDelete(
      kind: sessionDeleteKind,
      id: sessionId,
      deletedAt: DateTime.now(),
    );
    final lineIds = [
      for (final articleId in articleIds)
        lineDocIdFor(sessionId, articleId),
    ];
    final operations = <void Function(WriteBatch batch)>[
      for (final lineId in lineIds) ...[
        (batch) => batch.set(_lineTombstones.doc(lineId), {
              'kind': 'line',
              'deletedAt': pending.deletedAt,
            }),
        (batch) => batch.delete(_lines.doc(lineId)),
      ],
      (batch) => batch.set(_sessionTombstones.doc(sessionId), {
            'kind': 'session',
            'deletedAt': pending.deletedAt,
          }),
      (batch) => batch.delete(_sessions.doc(sessionId)),
    ];
    try {
      await _commit(operations).timeout(const Duration(seconds: 30));
      _setNotice(null);
      await _touchSynced();
    } on TimeoutException {
      _setNotice(StringsSv.syncPending);
      await _recordPendingDelete(pending);
    } on FirebaseException catch (e) {
      if (_isTransient(e)) {
        _setNotice(StringsSv.syncPending);
        await _recordPendingDelete(pending);
        return;
      }
      _setNotice(StringsSv.syncSaveFailed);
      throw CloudSyncException(StringsSv.syncSaveFailed);
    }
  }

  Future<void> deleteArticle(String id) {
    return _deleteRemote(
      pending: PendingDelete(
        kind: articleDeleteKind,
        id: id,
        deletedAt: DateTime.now(),
      ),
    );
  }

  /// Skickar en radering. Går den inte fram sparas den lokalt och försöker
  /// igen vid nästa synk, så att serverns kopia inte återuppstår i appen.
  Future<void> _deleteRemote({required PendingDelete pending}) async {
    try {
      await _commit(_tombstoneOps(pending))
          .timeout(const Duration(seconds: 20));
      _setNotice(null);
      await _clearPendingDelete(pending);
      await _touchSynced();
    } on TimeoutException {
      _setNotice(StringsSv.syncPending);
      await _recordPendingDelete(pending);
    } on FirebaseException catch (e) {
      if (_isTransient(e)) {
        _setNotice(StringsSv.syncPending);
        await _recordPendingDelete(pending);
        return;
      }
      _setNotice(StringsSv.syncSaveFailed);
      throw CloudSyncException(StringsSv.syncSaveFailed);
    }
  }

  Future<void> _recordPendingDelete(PendingDelete pending) async {
    final db = localDb;
    if (db == null) return;
    try {
      await _pendingStore(db).record(pending);
    } catch (e) {
      if (kDebugMode) debugPrint('Could not queue delete: $e');
    }
  }

  Future<void> _clearPendingDelete(PendingDelete pending) async {
    final db = localDb;
    if (db == null) return;
    try {
      await _pendingStore(db).remove(pending);
    } catch (e) {
      if (kDebugMode) debugPrint('Could not clear queued delete: $e');
    }
  }

  /// Firestore-operationerna för en tombstone. Raden tas bort på servern och
  /// ersätts av en tombstone så att andra telefoner också tar bort den.
  List<void Function(WriteBatch batch)> _tombstoneOps(PendingDelete pending) {
    if (pending.kind == articleDeleteKind) {
      return [
        (batch) => batch.set(_tombstones.doc(pending.id), {
              'kind': 'article',
              'deletedAt': pending.deletedAt,
            }),
        (batch) => batch.delete(_articles.doc(pending.id)),
      ];
    }
    if (pending.kind == sessionDeleteKind) {
      return [
        (batch) => batch.set(_sessionTombstones.doc(pending.id), {
              'kind': 'session',
              'deletedAt': pending.deletedAt,
            }),
        (batch) => batch.delete(_sessions.doc(pending.id)),
      ];
    }
    return [
      (batch) => batch.set(_lineTombstones.doc(pending.id), {
            'kind': 'line',
            'deletedAt': pending.deletedAt,
          }),
      (batch) => batch.delete(_lines.doc(pending.id)),
    ];
  }

  /// Skickar raderingar som väntat på uppkoppling. Det som inte går igenom
  /// ligger kvar i kön och försöker igen nästa gång.
  Future<void> _flushPendingDeletes(
    PendingDeletesStore store,
    List<PendingDelete> pending,
  ) async {
    for (final entry in pending) {
      try {
        await _commit(_tombstoneOps(entry))
            .timeout(const Duration(seconds: 12));
        await store.remove(entry);
        await _touchSynced();
      } catch (_) {
        _setNotice(StringsSv.syncPending);
        return;
      }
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
      await _touchSynced();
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
    final remoteArticles = await _read(_articles);
    final remoteSessions = await _read(_sessions);
    final remoteLines = await _read(_lines);
    final remoteTombstones = await _read(_tombstones);
    final remoteLineTombstones = await _read(_lineTombstones);
    final remoteSessionTombstones = await _read(_sessionTombstones);
    final remoteWasEmpty = remoteArticles.docs.isEmpty &&
        remoteSessions.docs.isEmpty &&
        remoteLines.docs.isEmpty &&
        remoteTombstones.docs.isEmpty &&
        remoteLineTombstones.docs.isEmpty &&
        remoteSessionTombstones.docs.isEmpty;

    final deletedAt = <String, DateTime>{};
    for (final doc in remoteTombstones.docs) {
      final time = timestampToDateTime(doc.data()['deletedAt']);
      if (time != null) deletedAt[doc.id] = time;
    }
    // Raderade offline-poster måste räknas som tombstone här också, annars
    // återuppstår de när servern fortfarande har kvar sin kopia.
    final pendingArticles = await _pendingFor(db, articleDeleteKind, deletedAt);

    final localArticles = {
      for (final row in await db.select(db.articles).get()) row.id: row,
    };
    final remoteArticleRows = <String, Article>{};
    for (final doc in remoteArticles.docs) {
      final row = articleFromMap(doc.id, doc.data());
      if (row != null) remoteArticleRows[row.id] = row;
    }
    final takenArticles = await _mergeArticles(
      db,
      localArticles,
      remoteArticleRows,
      deletedAt,
    );
    await _flushAfterMerge(
      db,
      pendingArticles,
      articleDeleteKind,
      takenArticles,
    );

    final localSessions = {
      for (final row in await db.select(db.inventorySessions).get()) row.id: row,
    };
    final remoteSessionRows = <String, InventorySession>{};
    for (final doc in remoteSessions.docs) {
      final row = sessionFromMap(doc.id, doc.data());
      if (row != null) remoteSessionRows[row.id] = row;
    }
    final sessionDeletedAt = <String, DateTime>{};
    for (final doc in remoteSessionTombstones.docs) {
      final time = timestampToDateTime(doc.data()['deletedAt']);
      if (time != null) sessionDeletedAt[doc.id] = time;
    }
    final pendingSessions =
        await _pendingFor(db, sessionDeleteKind, sessionDeletedAt);
    final takenSessions = await _mergeSessions(
      db,
      localSessions,
      remoteSessionRows,
      sessionDeletedAt,
    );
    await _flushAfterMerge(
      db,
      pendingSessions,
      sessionDeleteKind,
      takenSessions,
    );

    final lineDeletedAt = <String, DateTime>{};
    for (final doc in remoteLineTombstones.docs) {
      final time = timestampToDateTime(doc.data()['deletedAt']);
      if (time != null) lineDeletedAt[doc.id] = time;
    }
    final pendingLines = await _pendingFor(db, lineDeleteKind, lineDeletedAt);

    final localLines = {
      for (final row in await db.select(db.inventoryLines).get())
        lineDocId(row): row,
    };
    final remoteLineRows = <String, InventoryLine>{};
    for (final doc in remoteLines.docs) {
      final row = lineFromMap(doc.id, doc.data());
      if (row != null) remoteLineRows[lineDocId(row)] = row;
    }
    final takenLines = await _mergeLines(
      db,
      localLines,
      remoteLineRows,
      lineDeletedAt,
    );
    await _flushAfterMerge(db, pendingLines, lineDeleteKind, takenLines);
    return remoteWasEmpty;
  }

  /// Lägger in lokala, ännu ej skickade raderingar i tombstone-kartan och
  /// returnerar kön så att den kan skickas efter merge.
  Future<List<PendingDelete>> _pendingFor(
    AppDatabase db,
    String kind,
    Map<String, DateTime> deletedAt,
  ) async {
    try {
      final pending = await _pendingStore(db).load();
      for (final entry in pending) {
        if (entry.kind != kind) continue;
        final existing = deletedAt[entry.id];
        if (existing == null || entry.deletedAt.isAfter(existing)) {
          deletedAt[entry.id] = entry.deletedAt;
        }
      }
      return pending;
    } catch (e) {
      if (kDebugMode) debugPrint('Could not read queued deletes: $e');
      return const <PendingDelete>[];
    }
  }

  /// Skickar raderingar som väntat, men glömmer först dem som servern ändå har
  /// en nyare version av — annars skulle en uppdaterad vara raderas av misstag.
  Future<void> _flushAfterMerge(
    AppDatabase db,
    List<PendingDelete> pending,
    String kind,
    List<String> takenRemoteIds,
  ) async {
    if (pending.isEmpty) return;
    final store = _pendingStore(db);
    final taken = takenRemoteIds.toSet();
    final remaining = <PendingDelete>[];
    for (final entry in pending.where((entry) => entry.kind == kind)) {
      if (taken.contains(entry.id)) {
        try {
          await store.remove(entry);
        } catch (e) {
          if (kDebugMode) debugPrint('Could not drop stale delete: $e');
        }
      } else {
        remaining.add(entry);
      }
    }
    if (remaining.isNotEmpty) await _flushPendingDeletes(store, remaining);
  }

  Future<List<String>> _mergeArticles(
    AppDatabase db,
    Map<String, Article> local,
    Map<String, Article> remote,
    Map<String, DateTime> deletedAt,
  ) async {
    final plan = planMerge(
      local: local,
      remote: remote,
      deletedAt: deletedAt,
      updatedAtOf: (row) => row.updatedAt,
    );

    for (final id in plan.takeRemoteIds) {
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
    }
    for (final id in plan.deleteLocalIds) {
      await (db.delete(db.articles)..where((a) => a.id.equals(id))).go();
    }
    if (plan.pushLocalIds.isNotEmpty) {
      await pushArticles([
        for (final id in plan.pushLocalIds) local[id]!,
      ]);
    }
    return plan.takeRemoteIds;
  }

  Future<List<String>> _mergeSessions(
    AppDatabase db,
    Map<String, InventorySession> local,
    Map<String, InventorySession> remote,
    Map<String, DateTime> deletedAt,
  ) async {
    final plan = planMerge(
      local: local,
      remote: remote,
      deletedAt: deletedAt,
      updatedAtOf: (row) => row.updatedAt,
    );
    for (final id in plan.takeRemoteIds) {
      await db.into(db.inventorySessions).insertOnConflictUpdate(
            remote[id]!.toCompanion(false),
          );
    }
    for (final id in plan.deleteLocalIds) {
      // Raderade inventeringar tar sina räkningar med sig. Tombstones skrivs
      // också för raderna, annars ligger de kvar i molnet och kan komma
      // tillbaka som föräldralösa rader.
      final lineIds = [
        for (final line in await (db.select(db.inventoryLines)
              ..where((l) => l.sessionId.equals(id)))
            .get())
          lineDocId(line),
      ];
      await (db.delete(db.inventoryLines)
            ..where((l) => l.sessionId.equals(id)))
          .go();
      await (db.delete(db.inventorySessions)..where((s) => s.id.equals(id)))
          .go();
      if (lineIds.isNotEmpty) {
        await _bestEffort(() => _commit([
              for (final lineId in lineIds)
                (batch) => batch.set(_lineTombstones.doc(lineId), {
                      'kind': 'line',
                      'deletedAt': DateTime.now(),
                    }),
            ]));
      }
    }
    if (plan.pushLocalIds.isNotEmpty) {
      await _bestEffort(() => _commit([
            for (final id in plan.pushLocalIds)
              (batch) =>
                  batch.set(_sessions.doc(id), sessionToMap(local[id]!)),
          ]));
    }
    return plan.takeRemoteIds;
  }

  Future<List<String>> _mergeLines(
    AppDatabase db,
    Map<String, InventoryLine> local,
    Map<String, InventoryLine> remote,
    Map<String, DateTime> deletedAt,
  ) async {
    final plan = planMerge(
      local: local,
      remote: remote,
      deletedAt: deletedAt,
      updatedAtOf: (row) => row.updatedAt,
    );
    for (final id in plan.takeRemoteIds) {
      await db.into(db.inventoryLines).insertOnConflictUpdate(
            remote[id]!.toCompanion(false),
          );
    }
    for (final id in plan.deleteLocalIds) {
      final row = local[id];
      if (row != null) {
        await (db.delete(db.inventoryLines)
              ..where((l) => l.sessionId.equals(row.sessionId))
              ..where((l) => l.articleId.equals(row.articleId)))
            .go();
      }
    }
    if (plan.pushLocalIds.isNotEmpty) {
      await _bestEffort(() => _commit([
            for (final id in plan.pushLocalIds)
              (batch) => batch.set(_lines.doc(id), lineToMap(local[id]!)),
          ]));
    }
    return plan.takeRemoteIds;
  }

  Future<void> _bestEffort(Future<void> Function() write) async {
    try {
      await write().timeout(const Duration(seconds: 12));
      failedWrites.value = 0;
      _setNotice(null);
      await _touchSynced();
    } on TimeoutException {
      failedWrites.value += 1;
      _setNotice(StringsSv.syncPending);
    } on FirebaseException catch (e) {
      failedWrites.value += 1;
      _setNotice(_isTransient(e) ? StringsSv.syncPending : StringsSv.syncSaveFailed);
    }
  }

  /// Försöker skicka allt lokalt igen, t.ex. efter att nätet kommit tillbaka.
  /// Sant när allt gick fram, då nollas även räknaren för väntande ändringar.
  Future<bool> retryPendingWrites(AppDatabase db) async {
    try {
      await pushAllStrict(db);
      failedWrites.value = 0;
      _setNotice(null);
      await _touchSynced();
      return true;
    } catch (_) {
      _setNotice(StringsSv.syncOffline);
      return false;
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
        final pending = await _pendingFor(db, articleDeleteKind, deletedAt);
        final local = {
          for (final row in await db.select(db.articles).get()) row.id: row,
        };
        final taken =
            await _mergeArticles(db, local, remoteRows, deletedAt);
        await _flushAfterMerge(db, pending, articleDeleteKind, taken);
      }),
    );
    _listeners.add(
      _sessions.snapshots().listen((snap) async {
        final remoteRows = <String, InventorySession>{};
        for (final doc in snap.docs) {
          final row = sessionFromMap(doc.id, doc.data());
          if (row != null) remoteRows[row.id] = row;
        }
        final tombSnap = await _sessionTombstones.get();
        final deletedAt = <String, DateTime>{};
        for (final doc in tombSnap.docs) {
          final time = timestampToDateTime(doc.data()['deletedAt']);
          if (time != null) deletedAt[doc.id] = time;
        }
        final pending = await _pendingFor(db, sessionDeleteKind, deletedAt);
        final local = {
          for (final row in await db.select(db.inventorySessions).get())
            row.id: row,
        };
        final taken = await _mergeSessions(db, local, remoteRows, deletedAt);
        await _flushAfterMerge(db, pending, sessionDeleteKind, taken);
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
        final pending = await _pendingFor(db, lineDeleteKind, deletedAt);
        final local = {
          for (final row in await db.select(db.inventoryLines).get())
            lineDocId(row): row,
        };
        final taken = await _mergeLines(db, local, remoteRows, deletedAt);
        await _flushAfterMerge(db, pending, lineDeleteKind, taken);
      }),
    );
  }

  void stopRealtimeSync() {
    for (final sub in _listeners) {
      sub.cancel();
    }
    _listeners.clear();
  }
}
