import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/database.dart';
import '../../data/inventory_repository.dart';
import '../../data/user_message.dart';
import '../../domain/date_labels.dart';
import '../../domain/inventory_status.dart';
import '../../domain/session_retention.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';
import '../inventory/inventory_summary_screen.dart';
import 'compare_sessions_screen.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  /// Rensar avslutade inventeringar äldre än [defaultRetentionMonths].
  Future<void> _purgeOld(
    BuildContext context,
    WidgetRef ref,
    List<InventorySession> sessions,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final cutoff = retentionCutoff(DateTime.now());
    final ids = sessionsOlderThan(
      [
        for (final session in sessions)
          (id: session.id, completedAt: session.completedAt),
      ],
      cutoff,
    );
    if (ids.isEmpty) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(StringsSv.retentionNothing(defaultRetentionMonths)),
        ),
      );
      return;
    }
    final confirmed = await showBauhausConfirmDialog(
      context: context,
      title: StringsSv.retentionTitle,
      message: StringsSv.retentionBody(ids.length, defaultRetentionMonths),
      confirmLabel: StringsSv.retentionConfirm,
      destructive: true,
    );
    if (confirmed != true) return;
    try {
      final removed =
          await ref.read(inventoryRepositoryProvider).purgeSessions(ids);
      ref.invalidate(completedSessionsProvider);
      messenger.showSnackBar(
        SnackBar(content: Text(StringsSv.retentionDone(removed))),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(userMessage(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionsAsync = ref.watch(completedSessionsProvider);

    final sessions = sessionsAsync.asData?.value ?? const <InventorySession>[];
    final sessionCount = sessions.length;

    return Scaffold(
      appBar: BauhausAppBar(
        title: const Text(StringsSv.historyTitle),
        actions: [
          IconButton(
            tooltip: StringsSv.retentionAction,
            icon: const Icon(Icons.history_toggle_off),
            onPressed: sessionCount == 0
                ? null
                : () => _purgeOld(context, ref, sessions),
          ),
          IconButton(
            tooltip: StringsSv.compareTitle,
            icon: const Icon(Icons.compare_arrows),
            onPressed: sessionCount < 2
                ? null
                : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const CompareSessionsScreen(),
                      ),
                    ),
          ),
        ],
      ),
      body: sessionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => BauhausErrorState(error: e),
        data: (sessions) {
          if (sessions.isEmpty) {
            return const BauhausEmptyState(
              icon: Icons.history,
              title: StringsSv.historyEmpty,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(BauhausSpacing.md),
            itemCount: sessions.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final session = sessions[index];
              final completed = session.completedAt;
              return FutureBuilder<List<InventoryLineView>>(
                future: ref
                    .read(inventoryRepositoryProvider)
                    .summaryForSession(session.id),
                builder: (context, snapshot) {
                  final lines = snapshot.data ?? const [];
                  final under =
                      lines.where((l) => l.status == StockStatus.under).length;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      completed == null
                          ? session.id
                          : formatDateTime(completed),
                    ),
                    subtitle: Text(
                      StringsSv.historyLine(lines.length, under),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => InventorySummaryScreen(
                          sessionId: session.id,
                          historical: true,
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
