import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../database/database.dart';

class BackupExportService {
  BackupExportService(this._db);

  final AppDatabase _db;

  /// Writes the catalog and the inventory history to a real `.json` file and
  /// shares that file.
  ///
  /// Sharing a bare string (the previous behaviour) gives the receiver a wall
  /// of text and can exceed the Binder transaction limit on large catalogs.
  ///
  /// Round trip limitation: the in-app importer only reads `articles`
  /// (`sessions` and `lines` are exported for external tools). See the README.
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
    final stamp = DateTime.now()
        .toIso8601String()
        .split('.')
        .first
        .replaceAll(':', '-');
    final fileName = 'packinventering-backup-$stamp.json';
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(json);
    // `shareXFiles` is deprecated in share_plus 11 in favour of
    // `SharePlus.instance.share(ShareParams(...))`; kept until the rest of the
    // app moves to the new API.
    await Share.shareXFiles([XFile(file.path)], subject: fileName);
  }
}
