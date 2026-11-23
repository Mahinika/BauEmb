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

  /// Låter användaren ange en inbjudningskod utan att lämna listan, och synkar
  /// om direkt när kontot blivit medlem.
  Future<void> _enterJoinCode() async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _JoinCodeDialog(),
    );
    if (code == null || code.trim().isEmpty) return;
    try {
      await ref
          .read(teamActionsProvider)
          .joinTeamForCurrentUser(joinCode: code.trim());
      ref.invalidate(teamBootstrapProvider);
      ref.invalidate(currentTeamProvider);
      ref.invalidate(bootstrapProvider);
      ref.invalidate(articlesProvider);
      ref.read(syncNoticeProvider).value = null;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(StringsSv.teamJoined)),
      );
      await _syncNow();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(userMessage(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cloud = ref.watch(cloudSyncProvider);
    final showSync = ref.watch(authRequiredProvider) && cloud != null;

    final content = ValueListenableBuilder<String?>(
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
            // Saknar kontot medlemskap i lagret hjälper ingen omsynk: då behövs
            // en ny inbjudningskod, och den ska gå att ange direkt här.
            if (showSync && (cloud?.accessDenied.value ?? false))
              TextButton(
                style: actionStyle,
                onPressed: _syncing ? null : _enterJoinCode,
                child: const Text(StringsSv.teamJoinShort),
              ),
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

    if (!showSync) return content;
    // Väntande skrivningar visas överst: det är den enda raden som betyder att
    // något faktiskt inte är sparat på kontot.
    return ValueListenableBuilder<int>(
      valueListenable: cloud.failedWrites,
      builder: (context, failed, _) {
        if (failed <= 0) return content;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _failedRow(context, cloud, failed),
            content,
          ],
        );
      },
    );
  }

  /// Skrivningar som inte nått servern, med en knapp som försöker igen.
  Widget _failedRow(BuildContext context, CloudSync cloud, int failed) {
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          left: BorderSide(color: BauhausColors.red, width: 4),
          bottom: BorderSide(color: BauhausColors.divider),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: BauhausSpacing.sm),
      child: Row(
        children: [
          const Icon(Icons.cloud_off, size: 18, color: BauhausColors.red),
          const SizedBox(width: BauhausSpacing.sm),
          Expanded(
            child: Text(
              StringsSv.pendingWrites(failed),
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
          TextButton(
            onPressed: _syncing ? null : () => _retry(cloud),
            child: _syncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(StringsSv.tryAgain),
          ),
        ],
      ),
    );
  }

  Future<void> _retry(CloudSync cloud) async {
    if (_syncing) return;
    setState(() => _syncing = true);
    final ok = await cloud.retryPendingWrites(ref.read(databaseProvider));
    if (!mounted) return;
    setState(() => _syncing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? StringsSv.syncSuccess : StringsSv.syncOffline),
      ),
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

class _JoinCodeDialog extends StatefulWidget {
  const _JoinCodeDialog();

  @override
  State<_JoinCodeDialog> createState() => _JoinCodeDialogState();
}

class _JoinCodeDialogState extends State<_JoinCodeDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_controller.text.trim());

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(StringsSv.teamJoinCode),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        textInputAction: TextInputAction.done,
        decoration: const InputDecoration(
          labelText: StringsSv.teamJoinCode,
          hintText: 't.ex. ZTZNCG75',
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(StringsSv.cancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text(StringsSv.teamJoin),
        ),
      ],
    );
  }
}
