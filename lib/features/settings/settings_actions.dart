import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/article_repository.dart';
import '../../data/backup/backup_export.dart';
import '../../data/user_message.dart';
import '../../domain/catalog_examples.dart';
import '../../theme/bauhaus_widgets.dart';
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

/// Tar bort raderna som kommer från exempelkatalogen, så listan bara visar
/// lagrets egna artiklar. Raderingen går via papperskorgen, alltså samma
/// ångra-väg som allt annat.
Future<void> removeExampleArticles(BuildContext context, WidgetRef ref) async {
  final views = ref.read(articlesProvider).asData?.value ??
      const <ArticleView>[];
  final examples = views
      .where((view) => isExampleArticleName(view.article.name))
      .toList(growable: false);

  if (examples.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(StringsSv.removeExamplesNone)),
    );
    return;
  }

  final confirmed = await showBauhausConfirmDialog(
    context: context,
    title: StringsSv.removeExamples,
    message: StringsSv.removeExamplesConfirm(examples.length),
    confirmLabel: StringsSv.removeExamples,
    destructive: true,
  );
  if (confirmed != true) return;

  final repo = ref.read(articleRepositoryProvider);
  for (final view in examples) {
    await repo.deleteById(view.article.id);
  }
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(StringsSv.removeExamplesDone(examples.length))),
  );
}

/// Tar bort de artiklar som ligger kvar i appens gamla `users/{uid}/articles`
/// och som därför kopierades in i lagret vid uppgraderingen.
///
/// Raderingen går via papperskorgen, och tombstonen som skrivs ser till att
/// migreringen inte lägger tillbaka dem vid nästa inloggning.
Future<void> removeLegacyArticles(BuildContext context, WidgetRef ref) async {
  final uid = ref.read(authUserProvider).asData?.value?.uid;
  if (uid == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(StringsSv.removeLegacyNeedsLogin)),
    );
    return;
  }

  // Sökningen går mot Firestore och kan ta några sekunder på dåligt nät –
  // utan kvittering ser knappen död ut.
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(
    const SnackBar(
      duration: Duration(minutes: 1),
      content: Row(
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 12),
          Expanded(child: Text(StringsSv.checkingLegacy)),
        ],
      ),
    ),
  );
  Set<String> legacyIds;
  try {
    legacyIds = await ref.read(teamRepositoryProvider).legacyArticleIds(uid);
  } catch (e) {
    messenger.hideCurrentSnackBar();
    if (!context.mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(userMessage(e))));
    return;
  }
  messenger.hideCurrentSnackBar();

  final views = ref.read(articlesProvider).asData?.value ??
      const <ArticleView>[];
  final legacy = views
      .where((view) => legacyIds.contains(view.article.id))
      .toList(growable: false);
  if (legacy.isEmpty) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(StringsSv.removeLegacyNone)),
    );
    return;
  }

  if (!context.mounted) return;
  final confirmed = await showBauhausConfirmDialog(
    context: context,
    title: StringsSv.removeLegacy,
    message: StringsSv.removeLegacyConfirm(legacy.length),
    confirmLabel: StringsSv.removeLegacy,
    destructive: true,
  );
  if (confirmed != true) return;

  final repo = ref.read(articleRepositoryProvider);
  for (final view in legacy) {
    await repo.deleteById(view.article.id);
  }
  ref.invalidate(articlesProvider);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(StringsSv.removeLegacyDone(legacy.length))),
  );
}
