import 'dart:convert';

import 'package:share_plus/share_plus.dart';

import '../database/database.dart';

class BackupExportService {
  BackupExportService(this._db);

  final AppDatabase _db;

  Future<void> shareJsonBackup() async {
    final articles = await _db.select(_db.articles).get();
    final sessions = await _db.select(_db.inventorySessions).get();
    final lines = await _db.select(_db.inventoryLines).get();
    final payload = {
      'exportedAt': DateTime.now().toIso8601String(),
      'articles': articles.map((a) => a.toJson()).toList(),
      'sessions': sessions.map((s) => s.toJson()).toList(),
      'lines': lines.map((l) => l.toJson()).toList(),
    };
    final json = const JsonEncoder.withIndent('  ').convert(payload);
    await Share.share(json, subject: 'packinventering-backup.json');
  }
}
