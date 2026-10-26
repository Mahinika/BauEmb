import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/inventory_math.dart';
import '../../domain/inventory_status.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../order/order_lines_sheet.dart';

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
      appBar: AppBar(title: const Text(StringsSv.summary)),
      body: orderAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('${StringsSv.errorPrefix}$e')),
        data: (lines) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (lines.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    StringsSv.nothingToOrder,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    StringsSv.toOrder,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Expanded(child: OrderLinesSheet(lines: lines)),
              ],
              FutureBuilder(
                future: surplusFuture,
                builder: (context, snapshot) {
                  final surplus = (snapshot.data ?? [])
                      .where((line) => line.status == StockStatus.over)
                      .toList();
                  if (surplus.isEmpty) return const SizedBox.shrink();
                  return ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(
                        StringsSv.surplus,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      ...surplus.map(
                        (line) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(line.article.name),
                          subtitle: Text(line.article.sku),
                          trailing: Text(formatDelta(line.delta, line.unit)),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            child: const Text(StringsSv.backToOverview),
          ),
        ),
      ),
    );
  }
}
