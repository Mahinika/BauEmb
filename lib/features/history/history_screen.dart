import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/inventory_repository.dart';
import '../../domain/inventory_status.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';
import '../inventory/inventory_summary_screen.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionsAsync = ref.watch(completedSessionsProvider);

    return Scaffold(
      appBar: BauhausAppBar(title: const Text(StringsSv.historyTitle)),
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
                          : _formatDateTime(completed),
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

String _formatDateTime(DateTime value) {
  final local = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} '
      '${two(local.hour)}:${two(local.minute)}';
}
