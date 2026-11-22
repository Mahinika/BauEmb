import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/backup/backup_export.dart';
import '../../data/user_message.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';

/// Synkar manuellt och kvitterar med en rad i nederkanten.
Future<void> runManualSync(BuildContext context, WidgetRef ref) async {
  // Invalidate first: `manualSyncProvider` caches its completed future, so
  // without this the second tap would report success without syncing.
  ref.invalidate(manualSyncProvider);
  try {
    await ref.read(manualSyncProvider.future);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(StringsSv.syncSuccess)),
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(userMessage(e))),
    );
  }
}

/// Delar en JSON-backup av hela lagret.
Future<void> exportBackup(BuildContext context, WidgetRef ref) async {
  try {
    await BackupExportService(ref.read(databaseProvider)).shareJsonBackup();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(StringsSv.exportBackupDone)),
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(userMessage(e))),
    );
  }
}
