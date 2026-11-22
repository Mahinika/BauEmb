import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Delar en CSV-fil, t.ex. en inventeringsjämförelse, via systemets dela-meny.
class InventoryCompareExport {
  const InventoryCompareExport();

  Future<void> shareCsv({
    required String csv,
    required String fileName,
  }) async {
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, fileName));
    // BOM först, annars visar Excel åäö som skräptecken i UTF-8.
    await file.writeAsString('\uFEFF$csv');
    // Samma API som backup-exporten; `shareXFiles` är deprecated först i
    // share_plus 11 och byts i så fall överallt på en gång.
    await Share.shareXFiles([XFile(file.path)], subject: fileName);
  }
}
