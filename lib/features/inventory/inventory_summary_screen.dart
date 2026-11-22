import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/article_repository.dart';
import '../../data/inventory_repository.dart';
import '../../domain/inventory_status.dart';
import '../../domain/order_suggestion.dart';
import '../../domain/supplier.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';
import '../order/forecast_order_screen.dart';
import '../order/order_cards.dart';
import 'summary_report.dart';
import 'surplus_cards.dart';

class InventorySummaryScreen extends ConsumerStatefulWidget {
  const InventorySummaryScreen({
    super.key,
    required this.sessionId,
    this.historical = false,
  });

  final String sessionId;
  final bool historical;

  @override
  ConsumerState<InventorySummaryScreen> createState() =>
      _InventorySummaryScreenState();
}

class _InventorySummaryScreenState
    extends ConsumerState<InventorySummaryScreen> {
  late final Future<List<InventoryLineView>> _future;

  /// Behövs för att kunna dela sammanfattningen från appraden.
  List<InventoryLineView> _rows = const [];

  @override
  void initState() {
    super.initState();
    _future = ref
        .read(inventoryRepositoryProvider)
        .summaryForSession(widget.sessionId);
    _future.then<void>((rows) {
      if (!mounted) return;
      setState(() => _rows = rows);
    }, onError: (_) {});
  }

  /// Text med räknade antal, avvikelser och beställningsmängder per leverantör.
  Future<void> _shareSummary() async {
    final orders =
        ref.read(orderLinesProvider).asData?.value ?? const <OrderLineView>[];
    final quantities = <String, double>{
      for (final order in orders)
        order.article.article.id: order.suggestion.quantityToOrder,
    };
    final lines = [
      for (final row in _rows)
        SummaryReportLine(
          name: row.article.name,
          sku: row.article.sku,
          supplier: Supplier.tryParse(row.article.supplier),
          counted: row.countedQuantity,
          target: row.article.targetQuantity,
          unit: row.unit,
          orderQuantity: widget.historical
              ? null
              : quantities[row.article.id],
        ),
    ];
    await SharePlus.instance.share(
      ShareParams(
        text: buildSummaryReport(lines: lines, date: DateTime.now()),
        subject: StringsSv.shareSummary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final liveOrders = ref.watch(orderLinesProvider);
    // Bara pågående inventeringar: gamla inventeringar ska inte ge inköpsförslag.
    final forecastOrders = widget.historical
        ? const <ForecastOrder>[]
        : ref
                .watch(sessionForecastOrdersProvider(widget.sessionId))
                .asData
                ?.value ??
            const <ForecastOrder>[];

    return Scaffold(
      appBar: BauhausAppBar(
        title: const Text(StringsSv.summary),
        actions: [
          if (_rows.isNotEmpty)
            IconButton(
              tooltip: StringsSv.shareSummary,
              icon: const Icon(Icons.share_outlined),
              onPressed: _shareSummary,
            ),
        ],
      ),
      body: FutureBuilder<List<InventoryLineView>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return BauhausErrorState(error: snapshot.error!);
          }
          final rows = snapshot.data ?? const [];
          final orderLines = widget.historical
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
                  sessionId: widget.sessionId,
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
                OrderCards(lines: orderLines, readOnly: widget.historical),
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
              onPressed: () {
                if (widget.historical) {
                  Navigator.of(context).pop();
                } else {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                }
              },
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
