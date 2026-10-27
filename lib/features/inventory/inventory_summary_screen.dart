import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/inventory_repository.dart';
import '../../domain/inventory_status.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';
import '../order/order_lines_sheet.dart';
import 'surplus_lines_sheet.dart';

class InventorySummaryScreen extends ConsumerWidget {
  const InventorySummaryScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderLinesProvider);
    final surplusFuture = ref
        .read(inventoryRepositoryProvider)
        .summaryForSession(sessionId);

    return Scaffold(
      appBar: BauhausAppBar(title: const Text(StringsSv.summary)),
      body: orderAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => BauhausErrorState(error: e),
        data: (lines) {
          return FutureBuilder<List<InventoryLineView>>(
            future: surplusFuture,
            builder: (context, snapshot) {
              final surplus = (snapshot.data ?? [])
                  .where((line) => line.status == StockStatus.over)
                  .toList();
              final hasOrders = lines.isNotEmpty;
              final hasSurplus = surplus.isNotEmpty;

              if (!hasOrders && !hasSurplus) {
                return const BauhausEmptyState(
                  icon: Icons.check_circle_outline,
                  title: StringsSv.allOk,
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasOrders) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        BauhausSpacing.lg,
                        BauhausSpacing.lg,
                        BauhausSpacing.lg,
                        BauhausSpacing.sm,
                      ),
                      child: Text(
                        StringsSv.toOrder,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: BauhausColors.ink,
                            ),
                      ),
                    ),
                    Expanded(
                      flex: hasSurplus ? 2 : 1,
                      child: OrderLinesSheet(lines: lines),
                    ),
                  ] else
                    Padding(
                      padding: const EdgeInsets.all(BauhausSpacing.lg),
                      child: Text(
                        StringsSv.nothingToOrder,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  if (hasSurplus) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        BauhausSpacing.lg,
                        BauhausSpacing.sm,
                        BauhausSpacing.lg,
                        BauhausSpacing.sm,
                      ),
                      child: Text(
                        StringsSv.surplus,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: BauhausColors.ink,
                            ),
                      ),
                    ),
                    Expanded(
                      flex: hasOrders ? 1 : 1,
                      child: SurplusLinesSheet(lines: surplus),
                    ),
                  ],
                ],
              );
            },
          );
        },
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: BauhausColors.divider)),
        ),
        child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(BauhausSpacing.lg),
          child: FilledButton(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            child: const Text(StringsSv.backToOverview),
          ),
        ),
        ),
      ),
    );
  }
}
