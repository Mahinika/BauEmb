import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/sync/cloud_sync.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_widgets.dart';

Future<void> confirmSignOut(BuildContext context, WidgetRef ref) async {
  final confirmed = await showBauhausConfirmDialog(
    context: context,
    title: StringsSv.signOutTitle,
    message: StringsSv.signOutBody,
    confirmLabel: StringsSv.signOut,
    cancelLabel: StringsSv.cancel,
  );
  if (confirmed != true || !context.mounted) return;

  final cloud = ref.read(cloudSyncProvider);
  if (cloud != null) {
    try {
      await cloud.pushAllStrict(ref.read(databaseProvider));
    } on CloudSyncException {
      if (!context.mounted) return;
      final force = await showBauhausConfirmDialog(
        context: context,
        title: StringsSv.signOutTitle,
        message: StringsSv.signOutUnsynced,
        confirmLabel: StringsSv.signOutAnyway,
        cancelLabel: StringsSv.cancel,
      );
      if (force != true || !context.mounted) return;
    }
  }

  await ref.read(authRepositoryProvider).signOut();
  await ref.read(databaseProvider).clearUserData();
}
