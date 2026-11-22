import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/sync/cloud_sync.dart';
import '../../data/user_message.dart';
import '../../domain/date_labels.dart';
import '../../domain/sync_status.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_theme.dart';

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
          SnackBar(content: Text(userMessage(e))),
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
          return _statusLine(context, ref, showSync);
        }
        final actionStyle = TextButton.styleFrom(
          foregroundColor: BauhausColors.ink,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        );
        return MaterialBanner(
          content: Text(
            message,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          actions: [
            if (showSync)
              TextButton(
                style: actionStyle,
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
              style: actionStyle,
              onPressed: () => ref.read(syncNoticeProvider).value = null,
              child: const Text(StringsSv.dismiss),
            ),
          ],
        );
      },
    );
  }

  /// Ärlig statusrad när allt är som det ska: när synken senast gick igenom
  /// och hur många raderingar som väntar på uppkoppling. Hela raden går att
  /// trycka på för att synka direkt.
  Widget _statusLine(BuildContext context, WidgetRef ref, bool showSync) {
    if (!showSync) return const SizedBox.shrink();
    final SyncStatus? status = ref.watch(syncStatusProvider).asData?.value;
    if (status == null || status.isEmpty) return const SizedBox.shrink();

    final parts = <String>[
      if (status.lastSyncedAt != null)
        StringsSv.lastSynced(formatShortStamp(status.lastSyncedAt!)),
      if (status.hasPending) StringsSv.pendingDeletes(status.pendingDeletes),
    ];
    final muted = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: BauhausColors.muted,
        );

    return InkWell(
      onTap: _syncing ? null : _syncNow,
      // 48 dp höjd så raden går att träffa med handskar, som resten av appen.
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: BauhausSpacing.md),
        child: Row(
          children: [
            Icon(
              status.hasPending ? Icons.cloud_off : Icons.cloud_done,
              size: 16,
              color: BauhausColors.muted,
            ),
            const SizedBox(width: BauhausSpacing.sm),
            Expanded(child: Text(parts.join(' · '), style: muted)),
            if (_syncing)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Icon(Icons.sync, size: 16, color: BauhausColors.muted),
          ],
        ),
      ),
    );
  }
}
