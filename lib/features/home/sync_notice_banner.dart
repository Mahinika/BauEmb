import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/sync/cloud_sync.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';

class SyncNoticeBanner extends ConsumerStatefulWidget {
  const SyncNoticeBanner({super.key});

  @override
  ConsumerState<SyncNoticeBanner> createState() => _SyncNoticeBannerState();
}

class _SyncNoticeBannerState extends ConsumerState<SyncNoticeBanner> {
  var _syncing = false;

  Future<void> _syncNow() async {
    final cloud = ref.read(cloudSyncProvider);
    if (cloud == null || _syncing) return;
    setState(() => _syncing = true);
    try {
      await cloud.pullAndMerge(ref.read(databaseProvider));
      ref.invalidate(bootstrapProvider);
      ref.invalidate(articlesProvider);
      ref.read(syncNoticeProvider).value = null;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(StringsSv.syncSuccess)),
        );
      }
    } on CloudSyncException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${StringsSv.errorPrefix}$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final showSync = ref.watch(authRequiredProvider) &&
        ref.watch(cloudSyncProvider) != null;

    return ValueListenableBuilder<String?>(
      valueListenable: ref.watch(syncNoticeProvider),
      builder: (context, message, _) {
        if (message == null || message.isEmpty) {
          return const SizedBox.shrink();
        }
        return MaterialBanner(
          content: Text(message),
          actions: [
            if (showSync)
              TextButton(
                onPressed: _syncing ? null : _syncNow,
                child: _syncing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(StringsSv.syncNow),
              ),
            TextButton(
              onPressed: () => ref.read(syncNoticeProvider).value = null,
              child: const Text(StringsSv.dismiss),
            ),
          ],
        );
      },
    );
  }
}
