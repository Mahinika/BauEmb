import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../../strings_sv.dart';

const _uuid = Uuid();
const _codeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const _suppliers = {'rajapack', 'pacson'};
const _units = {'piece', 'pallet'};

/// A failure the user can act on. [message] is already localized.
class TeamException implements Exception {
  TeamException(this.message);

  final String message;

  @override
  String toString() => message;
}

class TeamMember {
  TeamMember({
    required this.uid,
    required this.displayName,
    required this.joinedAt,
  });

  final String uid;
  final String displayName;
  final DateTime joinedAt;
}

class TeamInfo {
  TeamInfo({
    required this.id,
    required this.name,
    required this.ownerUid,
    required this.joinCode,
  });

  final String id;
  final String name;
  final String ownerUid;
  final String joinCode;
}

class TeamRepository {
  TeamRepository(this._firestore);

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _legacyArticles(String uid) =>
      _userDoc(uid).collection('articles');

  DocumentReference<Map<String, dynamic>> _teamDoc(String teamId) =>
      _firestore.collection('teams').doc(teamId);

  DocumentReference<Map<String, dynamic>> _joinCodeDoc(String code) =>
      _firestore.collection('joinCodes').doc(code);

  Stream<String?> watchTeamId(String uid) {
    return _userDoc(uid).snapshots().map((snap) {
      final teamId = snap.data()?['teamId'];
      return teamId is String && teamId.isNotEmpty ? teamId : null;
    });
  }

  Future<String?> readTeamId(String uid) async {
    final snap = await _userDoc(uid).get();
    final teamId = snap.data()?['teamId'];
    return teamId is String && teamId.isNotEmpty ? teamId : null;
  }

  /// Only members may read a team document (see `firestore.rules`), so this
  /// must never be called for a team the signed-in user has not joined yet.
  /// Use [joinTeam] instead — it resolves the team through the join code.
  Future<TeamInfo?> readTeam(String teamId) async {
    final snap = await _teamDoc(teamId).get();
    if (!snap.exists) return null;
    final data = snap.data();
    if (data == null) return null;
    final name = data['name'];
    final ownerUid = data['ownerUid'];
    final joinCode = data['joinCode'];
    if (name is! String || ownerUid is! String || joinCode is! String) {
      return null;
    }
    return TeamInfo(
      id: teamId,
      name: name,
      ownerUid: ownerUid,
      joinCode: joinCode,
    );
  }

  Future<List<TeamMember>> listMembers(String teamId) async {
    final snap = await _teamDoc(teamId).collection('members').get();
    return snap.docs.map((doc) {
      final data = doc.data();
      final displayName = data['displayName'];
      final joinedAt = _time(data['joinedAt']);
      return TeamMember(
        uid: doc.id,
        displayName: displayName is String ? displayName : doc.id,
        joinedAt: joinedAt ?? DateTime.fromMillisecondsSinceEpoch(0),
      );
    }).toList()
      ..sort((a, b) => a.displayName.compareTo(b.displayName));
  }

  String _randomJoinCode() {
    final random = Random.secure();
    return List.generate(8, (_) => _codeChars[random.nextInt(_codeChars.length)])
        .join();
  }

  Future<bool> isMember(String teamId, String uid) async {
    final snap =
        await _teamDoc(teamId).collection('members').doc(uid).get();
    return snap.exists;
  }

  /// Ser till att [uid] finns som medlem i [teamId].
  ///
  /// En avbruten migrering kan lämna `users/{uid}.teamId` pekande på ett lager
  /// där medlemsraden aldrig skrevs — då nekar reglerna allt och kontot är
  /// utelåst. Reglerna tillåter ägaren att lägga till sig själv utan
  /// inbjudningskod, så appen kan laga raden själv i stället för att be om en
  /// kod som bara en medlem kan läsa.
  ///
  /// Returnerar true när kontot är medlem efter anropet.
  Future<bool> restoreOwnMembership({
    required String uid,
    required String displayName,
    required String teamId,
  }) async {
    try {
      if (await isMember(teamId, uid)) return true;
      final team = await _teamDoc(teamId).get();
      if (!team.exists || team.data()?['ownerUid'] != uid) return false;
      await _teamDoc(teamId).collection('members').doc(uid).set({
        'displayName': _displayName(displayName),
        'joinedAt': FieldValue.serverTimestamp(),
      });
      return true;
    } on FirebaseException {
      return false;
    }
  }

  /// Creates a team, its first member, the join-code lookup and the user's
  /// pointer to the team.
  ///
  /// The writes are sequential rather than batched on purpose: the rules use
  /// `exists()` / `get()` for later steps (the join code needs the team
  /// document, the user profile needs the member document), and rules reads
  /// are evaluated against committed state. Every step is idempotent to retry;
  /// a failure after step 1 can leave an unreachable team document behind,
  /// which is harmless because nothing points at it.
  Future<String> createTeam({
    required String uid,
    required String displayName,
    required String teamName,
  }) async {
    final teamId = _uuid.v4();
    final joinCode = _randomJoinCode();
    final safeTeamName =
        teamName.trim().isEmpty ? StringsSv.defaultTeamName : teamName.trim();
    try {
      await _teamDoc(teamId).set({
        'name': safeTeamName.length > 120
            ? safeTeamName.substring(0, 120)
            : safeTeamName,
        'ownerUid': uid,
        'joinCode': joinCode,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await _teamDoc(teamId).collection('members').doc(uid).set({
        'displayName': _displayName(displayName),
        'joinedAt': FieldValue.serverTimestamp(),
      });
      await _joinCodeDoc(joinCode).set({'teamId': teamId});
      await _userDoc(uid).set({'teamId': teamId});
    } on FirebaseException catch (e) {
      throw TeamException(_teamMessage(e, StringsSv.teamCreateFailed));
    }
    return teamId;
  }

  /// Resolves a join code to a team id without reading the team document
  /// (which only members may read).
  Future<String> _teamIdForJoinCode(String code) async {
    try {
      final snap = await _joinCodeDoc(code).get();
      final value = snap.data()?['teamId'];
      if (value is! String || value.isEmpty) {
        throw TeamException(StringsSv.teamJoinInvalidCode);
      }
      return value;
    } on FirebaseException catch (e) {
      throw TeamException(_teamMessage(e, StringsSv.teamJoinInvalidCode));
    }
  }

  /// Joins [joinCode] and points the user at that team.
  ///
  /// The team document itself is *not* read here: only members may read it,
  /// and the member-create rule re-checks the code server-side
  /// (`request.resource.data.joinCode == teamDoc(teamId).data.joinCode`).
  Future<String> joinTeam({
    required String uid,
    required String displayName,
    required String joinCode,
  }) async {
    final normalized = joinCode.trim().toUpperCase();
    if (normalized.isEmpty) {
      throw TeamException(StringsSv.teamJoinInvalidCode);
    }

    final teamId = await _teamIdForJoinCode(normalized);

    try {
      // The rule validates the code against the team document, so a stale or
      // rotated code fails here with permission-denied.
      await _teamDoc(teamId).collection('members').doc(uid).set({
        'displayName': _displayName(displayName),
        'joinedAt': FieldValue.serverTimestamp(),
        'joinCode': normalized,
      });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw TeamException(StringsSv.teamJoinInvalidCode);
      }
      throw TeamException(_teamMessage(e, StringsSv.teamJoinNoAccess));
    }

    try {
      // Requires the member document written above, so it cannot share a batch
      // with it (rules reads do not see uncommitted writes).
      await _userDoc(uid).set({'teamId': teamId});
    } on FirebaseException catch (e) {
      throw TeamException(_teamMessage(e, StringsSv.teamJoinNoAccess));
    }
    return teamId;
  }

  Future<String> rotateJoinCode({
    required String teamId,
    required String ownerUid,
  }) async {
    final team = await readTeam(teamId);
    if (team == null || team.ownerUid != ownerUid) {
      throw TeamException(StringsSv.teamOwnerOnlyCode);
    }
    final newCode = _randomJoinCode();
    try {
      final batch = _firestore.batch();
      batch.delete(_joinCodeDoc(team.joinCode));
      batch.set(_joinCodeDoc(newCode), {'teamId': teamId});
      batch.update(_teamDoc(teamId), {
        'joinCode': newCode,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    } on FirebaseException catch (e) {
      throw TeamException(_teamMessage(e, StringsSv.teamOwnerOnlyCode));
    }
    return newCode;
  }

  /// Removes [memberUid] and rotates the join code, so the removed person can
  /// not re-join with a code they still remember.
  Future<String?> removeMember({
    required String teamId,
    required String ownerUid,
    required String memberUid,
  }) async {
    final team = await readTeam(teamId);
    if (team == null || team.ownerUid != ownerUid) {
      throw TeamException(StringsSv.teamOwnerOnlyRemove);
    }
    if (memberUid == ownerUid) {
      throw TeamException(StringsSv.teamOwnerCannotRemoveSelf);
    }
    try {
      await _teamDoc(teamId).collection('members').doc(memberUid).delete();
    } on FirebaseException catch (e) {
      throw TeamException(_teamMessage(e, StringsSv.teamOwnerOnlyRemove));
    }
    try {
      return await rotateJoinCode(teamId: teamId, ownerUid: ownerUid);
    } on TeamException {
      // The member is gone; a failed rotation is worth surfacing but must not
      // hide the successful removal.
      return null;
    }
  }

  /// Copies legacy `users/{uid}/...` into `teams/{teamId}/...` if present.
  ///
  /// Legacy documents predate several required fields, so every row is passed
  /// through a transform that fills in defaults and drops rows the current
  /// rules would reject — otherwise one bad document fails the whole batch
  /// with `permission-denied` and blocks the upgrade.
  /// Flyttar kvarvarande `users/{uid}/...` till befintligt lagret om migreringen
  /// avbröts efter att [teamId] skrevs på kontot (vanligt vid manuell lagerväg).
  Future<bool> finishLegacyMigrationIfNeeded({
    required String uid,
    required String teamId,
  }) async {
    final legacyArticles = await _legacyArticles(uid).limit(1).get();
    if (legacyArticles.docs.isEmpty) return false;

    final teamArticles =
        await _teamDoc(teamId).collection('articles').limit(1).get();
    await _copyLegacyUserDataToTeam(
      uid: uid,
      teamId: teamId,
      onlyMissing: teamArticles.docs.isNotEmpty,
    );
    return true;
  }

  Future<String?> migrateLegacyPersonalData({
    required String uid,
    required String displayName,
    required String teamName,
  }) async {
    final existingTeamId = await readTeamId(uid);
    if (existingTeamId != null) return existingTeamId;

    final legacyArticles = await _legacyArticles(uid).limit(1).get();
    final hasLegacy = legacyArticles.docs.isNotEmpty;
    if (!hasLegacy) return null;

    final teamId = await createTeam(
      uid: uid,
      displayName: displayName,
      teamName: teamName,
    );

    await _copyLegacyUserDataToTeam(uid: uid, teamId: teamId);

    return teamId;
  }

  /// Id:n som ligger kvar i den gamla `users/{uid}/...`-strukturen.
  ///
  /// Används för att kunna erbjuda en städning av de rader som en tidigare
  /// version kopierade in i lagret.
  Future<Set<String>> legacyArticleIds(String uid) async {
    final docs = await _legacyArticles(uid).get();
    return docs.docs.map((doc) => doc.id).toSet();
  }

  Future<void> _copyLegacyUserDataToTeam({
    required String uid,
    required String teamId,
    bool onlyMissing = false,
  }) async {
    await _copyCollection(
      uid: uid,
      teamId: teamId,
      name: 'articles',
      onlyMissing: onlyMissing,
      transform: (_, data) => _legacyArticle(data),
    );
    await _copyCollection(
      uid: uid,
      teamId: teamId,
      name: 'sessions',
      onlyMissing: onlyMissing,
      transform: (_, data) => _legacySession(data),
    );
    await _copyCollection(
      uid: uid,
      teamId: teamId,
      name: 'lines',
      onlyMissing: onlyMissing,
      transform: _legacyLine,
    );
    await _copyCollection(
      uid: uid,
      teamId: teamId,
      name: 'tombstones',
      onlyMissing: onlyMissing,
      transform: (_, data) => {
        'kind': 'article',
        'deletedAt': _time(data['deletedAt']) ?? DateTime.now(),
      },
    );
    await _copyCollection(
      uid: uid,
      teamId: teamId,
      name: 'lineTombstones',
      onlyMissing: onlyMissing,
      transform: (_, data) => {
        'kind': 'line',
        'deletedAt': _time(data['deletedAt']) ?? DateTime.now(),
      },
    );
  }

  /// Copies one collection in chunks, skipping rows the transform rejects.
  ///
  /// A document whose id breaks `isSafeId` (or the longer line id form) is
  /// skipped as well: one bad id would otherwise fail the whole batch with
  /// `permission-denied` and block the upgrade.
  Future<void> _copyCollection({
    required String uid,
    required String teamId,
    required String name,
    required Map<String, dynamic>? Function(String id, Map<String, dynamic> data)
        transform,
    bool onlyMissing = false,
  }) async {
    final maxIdLength = name.endsWith('lines') || name == 'lineTombstones'
        ? 161
        : 80;
    final existingIds = onlyMissing
        ? (await _teamDoc(teamId).collection(name).get())
            .docs
            .map((doc) => doc.id)
            .toSet()
        : <String>{};
    // Rader som användaren raderat i lagret finns kvar som tombstone. Utan den
    // här kontrollen kopierades de tillbaka vid nästa inloggning, så en
    // städning aldrig bet.
    final tombstoneIds = await _tombstonedIds(teamId, name);
    final legacy = await _userDoc(uid).collection(name).get();
    final rows = <MapEntry<String, Map<String, dynamic>>>[];
    for (final doc in legacy.docs) {
      if (onlyMissing && existingIds.contains(doc.id)) continue;
      if (tombstoneIds.contains(doc.id)) continue;
      if (!_isSafeId(doc.id, maxIdLength)) continue;
      final transformed = transform(doc.id, doc.data());
      if (transformed == null) continue;
      rows.add(MapEntry(doc.id, transformed));
    }
    const batchLimit = 400;
    for (var i = 0; i < rows.length; i += batchLimit) {
      final batch = _firestore.batch();
      final end = min(i + batchLimit, rows.length);
      for (var j = i; j < end; j++) {
        batch.set(
          _teamDoc(teamId).collection(name).doc(rows[j].key),
          rows[j].value,
        );
      }
      await batch.commit();
    }
  }

  /// Id:n som raderats i lagret (tombstones) för en samling.
  Future<Set<String>> _tombstonedIds(String teamId, String collection) async {
    final tombstones = switch (collection) {
      'articles' => 'tombstones',
      'lines' => 'lineTombstones',
      'sessions' => 'sessionTombstones',
      _ => null,
    };
    if (tombstones == null) return const {};
    final docs = await _teamDoc(teamId).collection(tombstones).get();
    return docs.docs.map((doc) => doc.id).toSet();
  }

  Map<String, dynamic>? _legacyArticle(Map<String, dynamic> data) {
    final supplier = data['supplier'];
    final sku = _text(data['sku'], 120);
    final name = _text(data['name'], 300);
    if (supplier is! String || !_suppliers.contains(supplier)) return null;
    if (sku == null || name == null) return null;
    final unit = data['unit'] is String && _units.contains(data['unit'])
        ? data['unit'] as String
        : 'piece';
    final ppp = _positiveInt(data['piecesPerPallet'], 1000000);
    final price = _boundedDouble(data['unitPriceExVat'], 0, 100000000);
    final target = _boundedDouble(data['targetQuantity'], 0, 10000000) ?? 0;
    final sort = _boundedInt(data['sortOrder'], -1000000, 1000000) ?? 0;
    final url = _text(data['productUrl'], 1000);
    return {
      'supplier': supplier,
      'sku': sku,
      'name': name,
      'productUrl': url != null &&
              (url.startsWith('http://') || url.startsWith('https://'))
          ? url
          : null,
      'unit': unit,
      'piecesPerPallet': ppp,
      'unitPriceExVat': price,
      'priceUnitLabel': _text(data['priceUnitLabel'], 120),
      'targetQuantity': target,
      'sortOrder': sort,
      'notes': _text(data['notes'], 4000),
      'manualOrder': data['manualOrder'] == true,
      'updatedAt': _time(data['updatedAt']) ?? DateTime.now(),
      'orderedAt': _time(data['orderedAt']),
      'orderedBy': _text(data['orderedBy'], 128),
    };
  }

  Map<String, dynamic>? _legacySession(Map<String, dynamic> data) {
    final startedAt = _time(data['startedAt']);
    if (startedAt == null) return null;
    final completedAt = _time(data['completedAt']);
    return {
      'startedAt': startedAt,
      'completedAt': completedAt,
      'note': _text(data['note'], 2000),
      'updatedAt': _time(data['updatedAt']) ?? startedAt,
      'startedBy': _text(data['startedBy'], 128),
      'completedBy': _text(data['completedBy'], 128),
    };
  }

  Map<String, dynamic>? _legacyLine(String id, Map<String, dynamic> data) {
    final sessionId = data['sessionId'];
    final articleId = data['articleId'];
    final counted = _boundedDouble(data['countedQuantity'], 0, 10000000);
    if (sessionId is! String || articleId is! String || counted == null) {
      return null;
    }
    // The rule requires the document id to encode the pair exactly.
    if (id != '${sessionId}_$articleId') return null;
    return {
      'sessionId': sessionId,
      'articleId': articleId,
      'countedQuantity': counted,
      'updatedAt': _time(data['updatedAt']) ?? DateTime.now(),
      'countedBy': _text(data['countedBy'], 128),
    };
  }

  bool _isSafeId(String id, int maxLength) =>
      id.length <= maxLength && RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(id);

  String _displayName(String displayName) {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) return 'Användare';
    return trimmed.length > 120 ? trimmed.substring(0, 120) : trimmed;
  }

  String _teamMessage(FirebaseException e, String fallback) {
    if (e.code == 'unavailable' || e.code == 'network-request-failed') {
      return StringsSv.authNetwork;
    }
    return fallback;
  }

  String? _text(Object? value, int maxLength) {
    if (value is! String) return null;
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed.length > maxLength) return null;
    return trimmed;
  }

  int? _positiveInt(Object? value, int max) {
    if (value is! num) return null;
    final v = value.toInt();
    if (v <= 0 || v > max) return null;
    return v;
  }

  int? _boundedInt(Object? value, int min, int max) {
    if (value is! num) return null;
    final v = value.toInt();
    if (v < min || v > max) return null;
    return v;
  }

  double? _boundedDouble(Object? value, double min, double max) {
    if (value is! num) return null;
    final v = value.toDouble();
    if (v < min || v > max) return null;
    return v;
  }

  DateTime? _time(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
