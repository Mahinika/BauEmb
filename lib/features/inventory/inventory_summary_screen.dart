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
import '../order/order_cards.dart';
import 'surplus_cards.dart';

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

          if (orderLines.isEmpty &&
              surplus.isEmpty &&
              forecastOrders.isEmpty) {
            return const BauhausEmptyState(
              icon: Icons.check_circle_outline,
              title: StringsSv.allOk,
            );
          }

          // En lista för hela sammanfattningen: prognosbandet överst, sedan
          // att beställa och överskott med samma kort som resten av appen.
          return ListView(
            padding: const EdgeInsets.only(bottom: BauhausSpacing.xl),
            children: [
              if (forecastOrders.isNotEmpty)
                _ForecastOrderBanner(
                  sessionId: sessionId,
                  count: forecastOrders.length,
                ),
              const BauhausSectionHeader(label: StringsSv.toOrder),
              if (orderLines.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: BauhausSpacing.md,
                  ),
                  child: Text(
                    StringsSv.nothingToOrder,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                )
              else
                OrderCards(lines: orderLines, readOnly: historical),
              if (surplus.isNotEmpty) ...[
                const BauhausSectionHeader(label: StringsSv.surplus),
                SurplusCards(lines: surplus),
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
