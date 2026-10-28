import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();
const _codeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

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

  Future<String> createTeam({
    required String uid,
    required String displayName,
    required String teamName,
  }) async {
    final teamId = _uuid.v4();
    final joinCode = _randomJoinCode();
    final now = FieldValue.serverTimestamp();
    await _teamDoc(teamId).set({
      'name': teamName.trim().isEmpty ? 'Packlager' : teamName.trim(),
      'ownerUid': uid,
      'joinCode': joinCode,
      'updatedAt': now,
    });
    final batch = _firestore.batch();
    batch.set(_firestore.collection('joinCodes').doc(joinCode), {
      'teamId': teamId,
    });
    batch.set(_teamDoc(teamId).collection('members').doc(uid), {
      'displayName': displayName,
      'joinedAt': now,
    });
    batch.set(_userDoc(uid), {'teamId': teamId});
    await batch.commit();
    return teamId;
  }

  Future<String> joinTeam({
    required String uid,
    required String displayName,
    required String joinCode,
  }) async {
    final normalized = joinCode.trim().toUpperCase();
    final codeSnap =
        await _firestore.collection('joinCodes').doc(normalized).get();
    final teamId = codeSnap.data()?['teamId'];
    if (teamId is! String || teamId.isEmpty) {
      throw Exception('Ogiltig kod');
    }
    final teamSnap = await _teamDoc(teamId).get();
    if (!teamSnap.exists) {
      throw Exception('Lagret finns inte');
    }
    final teamJoinCode = teamSnap.data()?['joinCode'];
    if (teamJoinCode is! String || teamJoinCode != normalized) {
      throw Exception('Ogiltig kod');
    }
    final batch = _firestore.batch();
    batch.set(_teamDoc(teamId).collection('members').doc(uid), {
      'displayName': displayName,
      'joinedAt': FieldValue.serverTimestamp(),
      'joinCode': normalized,
    });
    batch.set(_userDoc(uid), {'teamId': teamId});
    await batch.commit();
    return teamId;
  }

  Future<String> rotateJoinCode({
    required String teamId,
    required String ownerUid,
  }) async {
    final team = await readTeam(teamId);
    if (team == null || team.ownerUid != ownerUid) {
      throw Exception('Endast ägaren kan byta kod');
    }
    final newCode = _randomJoinCode();
    final batch = _firestore.batch();
    batch.delete(_firestore.collection('joinCodes').doc(team.joinCode));
    batch.set(_firestore.collection('joinCodes').doc(newCode), {
      'teamId': teamId,
    });
    batch.update(_teamDoc(teamId), {
      'joinCode': newCode,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return newCode;
  }

  Future<void> removeMember({
    required String teamId,
    required String ownerUid,
    required String memberUid,
  }) async {
    final team = await readTeam(teamId);
    if (team == null || team.ownerUid != ownerUid) {
      throw Exception('Endast ägaren kan ta bort medlemmar');
    }
    if (memberUid == ownerUid) {
      throw Exception('Du kan inte ta bort dig själv som ägare');
    }
    await _teamDoc(teamId).collection('members').doc(memberUid).delete();
  }

  /// Copies legacy `users/{uid}/...` into `teams/{teamId}/...` if present.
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

    final batchLimit = 400;
    Future<void> copyCollection(
      String name,
      Map<String, dynamic> Function(Map<String, dynamic>) transform,
    ) async {
      final legacy =
          await _userDoc(uid).collection(name).get();
      for (var i = 0; i < legacy.docs.length; i += batchLimit) {
        final batch = _firestore.batch();
        final end = min(i + batchLimit, legacy.docs.length);
        for (var j = i; j < end; j++) {
          final doc = legacy.docs[j];
          batch.set(
            _teamDoc(teamId).collection(name).doc(doc.id),
            transform(doc.data()),
          );
        }
        await batch.commit();
      }
    }

    await copyCollection('articles', (data) => data);
    await copyCollection('sessions', (data) => data);
    await copyCollection('lines', (data) => data);
    await copyCollection('tombstones', (data) => data);
    await copyCollection('lineTombstones', (data) => data);

    return teamId;
  }

  DateTime? _time(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
