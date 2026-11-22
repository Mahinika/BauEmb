import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/article_repository.dart';
import '../../data/inventory_repository.dart';
import '../../domain/inventory_status.dart';
import '../../domain/order_suggestion.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';
import '../order/forecast_order_screen.dart';
import '../order/order_lines_sheet.dart';
import 'surplus_lines_sheet.dart';

class InventorySummaryScreen extends ConsumerWidget {
  const InventorySummaryScreen({
    super.key,
    required this.sessionId,
    this.historical = false,
  });

  final String sessionId;
  final bool historical;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryFuture =
        ref.read(inventoryRepositoryProvider).summaryForSession(sessionId);
    final liveOrders = ref.watch(orderLinesProvider);
    // Bara pågående inventeringar: gamla inventeringar ska inte ge inköpsförslag.
    final forecastOrders = historical
        ? const <ForecastOrder>[]
        : ref.watch(sessionForecastOrdersProvider(sessionId)).asData?.value ??
            const <ForecastOrder>[];

    return Scaffold(
      appBar: BauhausAppBar(title: const Text(StringsSv.summary)),
      body: FutureBuilder<List<InventoryLineView>>(
        future: summaryFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return BauhausErrorState(error: snapshot.error!);
          }
          final rows = snapshot.data ?? const [];
          final orderLines = historical
              ? _historicalOrderLines(rows)
              : liveOrders.asData?.value ?? const [];
          final surplus =
              rows.where((line) => line.status == StockStatus.over).toList();
          final hasOrders = orderLines.isNotEmpty;
          final hasSurplus = surplus.isNotEmpty;

          if (!hasOrders && !hasSurplus && forecastOrders.isEmpty) {
            return const BauhausEmptyState(
              icon: Icons.check_circle_outline,
              title: StringsSv.allOk,
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (forecastOrders.isNotEmpty)
                _ForecastOrderBanner(
                  sessionId: sessionId,
                  count: forecastOrders.length,
                ),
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
                  child: OrderLinesSheet(
                    lines: orderLines,
                    readOnly: historical,
                  ),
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
                Expanded(child: SurplusLinesSheet(lines: surplus)),
              ],
            ],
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

List<OrderLineView> _historicalOrderLines(List<InventoryLineView> rows) {
  final lines = <OrderLineView>[];
  for (final row in rows) {
    final article = row.article;
    final suggestion = suggestOrder(
      targetQuantity: article.targetQuantity,
      countedQuantity: row.countedQuantity,
      manualOrder: article.manualOrder,
      orderedAt: article.orderedAt,
    );
    if (suggestion == null) continue;
    lines.add(
      OrderLineView(
        article: ArticleView(
          article: article,
          lastCountedQuantity: row.countedQuantity,
        ),
        suggestion: suggestion,
      ),
    );
  }
  return lines;
}

/// Tunt band överst i sammanfattningen: artiklarna som behöver beställas nu
/// enligt förbrukningsprognosen, med länk till förslagen.
class _ForecastOrderBanner extends StatelessWidget {
  const _ForecastOrderBanner({required this.sessionId, required this.count});

  final String sessionId;
  final int count;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ForecastOrderScreen(sessionId: sessionId),
        ),
      ),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        color: BauhausColors.yellow,
        padding: const EdgeInsets.symmetric(horizontal: BauhausSpacing.lg),
        child: Row(
          children: [
            const Icon(Icons.shopping_cart_outlined, color: BauhausColors.ink),
            const SizedBox(width: BauhausSpacing.sm),
            Expanded(
              child: Text(
                StringsSv.forecastOrderCount(count),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: BauhausColors.ink,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: BauhausColors.ink),
          ],
        ),
      ),
    );
  }
}
