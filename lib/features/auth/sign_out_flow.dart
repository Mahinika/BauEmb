import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/sync/cloud_sync.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';

Future<void> confirmSignOut(BuildContext context, WidgetRef ref) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text(StringsSv.signOutTitle),
      content: const Text(StringsSv.signOutBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text(StringsSv.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text(StringsSv.signOut),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;

  final cloud = ref.read(cloudSyncProvider);
  if (cloud != null) {
    try {
      await cloud.pushAllStrict(ref.read(databaseProvider));
    } on CloudSyncException {
      if (!context.mounted) return;
      final force = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text(StringsSv.signOutTitle),
          content: const Text(StringsSv.signOutUnsynced),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text(StringsSv.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text(StringsSv.signOutAnyway),
            ),
          ],
        ),
      );
      if (force != true || !context.mounted) return;
    }
  }

  await ref.read(authRepositoryProvider).signOut();
  await ref.read(databaseProvider).clearUserData();
}
