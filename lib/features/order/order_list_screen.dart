import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/article_price.dart';
import '../../domain/inventory_math.dart';
import '../../domain/supplier.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';
import '../sheet/sheet_table.dart';
import '../../domain/restock_forecast.dart';
import 'on_the_way_label.dart';
import 'order_cards.dart';
import 'order_lines_sheet.dart';

class OrderListScreen extends ConsumerWidget {
  const OrderListScreen({super.key, this.embeddedInShell = false});

  final bool embeddedInShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final linesAsync = ref.watch(orderLinesProvider);
    final onTheWayAsync = ref.watch(onTheWayLinesProvider);
    final members = ref.watch(teamMembersProvider).asData?.value ?? const [];
    final memberNames = {for (final m in members) m.uid: m.displayName};
    final useCards = prefersCards(ref, MediaQuery.sizeOf(context).width);
    final leadTimes =
        ref.watch(leadTimesProvider).asData?.value ?? defaultLeadTimes;

    return Scaffold(
      appBar: BauhausAppBar(
        title: const Text(StringsSv.toOrder),
        automaticallyImplyLeading: !embeddedInShell,
        actions: [
          IconButton(
            tooltip: useCards ? StringsSv.viewTable : StringsSv.viewCards,
            icon: Icon(
              useCards ? Icons.table_rows_outlined : Icons.view_agenda_outlined,
            ),
            onPressed: () => toggleCardView(ref, useCards),
          ),
          linesAsync.maybeWhen(
            data: (lines) {
              if (lines.isEmpty) return const SizedBox.shrink();
              return IconButton(
                tooltip: StringsSv.shareOrderPerSupplier,
                icon: const Icon(Icons.share_outlined),
                onPressed: () => _shareBySupplier(context, lines),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
          linesAsync.maybeWhen(
            data: (lines) {
              if (lines.isEmpty) return const SizedBox.shrink();
              return IconButton(
                tooltip: StringsSv.copyAllSkus,
                icon: const Icon(Icons.copy_all),
                onPressed: () => copyOrderSku(
                  context,
                  lines.map((line) => line.article.article.sku).join('\n'),
                  copiedMessage: StringsSv.skusCopied,
                ),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: linesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => BauhausErrorState(error: e),
        data: (lines) {
          final onTheWay = onTheWayAsync.asData?.value ?? const [];
          if (lines.isEmpty && onTheWay.isEmpty) {
            return const BauhausEmptyState(
              icon: Icons.shopping_cart_outlined,
              title: StringsSv.nothingToOrder,
            );
          }
          final summary = summarizeOrderLinePrices(
            lines
                .map(
                  (line) => OrderLinePriceInput(
                    unitPriceExVat: line.article.article.unitPriceExVat,
                    priceUnitLabel: line.article.article.priceUnitLabel,
                    quantityToOrder: line.suggestion.quantityToOrder,
                    orderUnit: line.article.unit,
                    piecesPerPallet: line.article.article.piecesPerPallet,
                  ),
                )
                .toList(),
          );
          final totalHeader = _TotalHeader(summary: summary);

          if (useCards) {
            return ListView(
              children: [
                if (lines.isNotEmpty) const _OrderExplainer(),
                if (lines.isNotEmpty) ...[
                  totalHeader,
                  OrderCards(lines: lines),
                ],
                if (onTheWay.isNotEmpty) ...[
                  const BauhausSectionHeader(label: StringsSv.onTheWay),
                  OnTheWayList(
                    articles: onTheWay,
                    memberNames: memberNames,
                    leadTimes: leadTimes,
                  ),
                ],
                const SizedBox(height: BauhausSpacing.xl),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (lines.isNotEmpty) const _OrderExplainer(),
              if (lines.isNotEmpty) ...[
                totalHeader,
                Expanded(child: OrderLinesSheet(lines: lines)),
              ],
              if (onTheWay.isNotEmpty) ...[
                const BauhausSectionHeader(label: StringsSv.onTheWay),
                SizedBox(
                  height: 160,
                  child: SheetTable(
                    rowCount: onTheWay.length,
                    frozenLabel: StringsSv.name,
                    frozenWidth: 160,
                    columns: const [
                      SheetColumn(label: StringsSv.sku, width: 112),
                      SheetColumn(label: StringsSv.supplier, width: 96),
                    ],
                    frozenCell: (context, row) =>
                        SheetText(onTheWay[row].article.name),
                    cellBuilder: (context, row, column) {
                      final view = onTheWay[row];
                      if (column == 0) {
                        return SheetText(view.article.sku);
                      }
                      return SheetText(
                        onTheWayLabel(
                          view: view,
                          memberNames: memberNames,
                          leadTime: leadTimes[view.supplier] ??
                              rajapackLeadTime,
                        ),
                        maxLines: 2,
                      );
                    },
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

Future<void> _shareBySupplier(
  BuildContext context,
  List<OrderLineView> lines,
) async {
  final buffer = StringBuffer();
  for (final supplier in Supplier.values) {
    final supplierLines =
        lines.where((l) => l.article.supplier == supplier).toList();
    if (supplierLines.isEmpty) continue;
    buffer.writeln(supplier.labelSv);
    var total = 0.0;
    for (final line in supplierLines) {
      final article = line.article.article;
      final qty = line.suggestion.quantityToOrder;
      buffer.writeln(
        '${article.sku}\t${formatQuantity(qty, line.article.unit)}',
      );
      final lineTotal = orderLineTotalExVat(
        unitPriceExVat: article.unitPriceExVat,
        priceUnitLabel: article.priceUnitLabel,
        quantityToOrder: qty,
        orderUnit: line.article.unit,
        piecesPerPallet: article.piecesPerPallet,
      );
      if (lineTotal != null) total += lineTotal;
    }
    if (total > 0) {
      buffer.writeln('${StringsSv.orderTotalExVat}: ${formatSekExVat(total)}');
    }
    buffer.writeln();
  }
  await SharePlus.instance.share(
    ShareParams(text: buffer.toString().trim(), subject: StringsSv.shareOrder),
  );
}

Future<void> copyOrderSku(
  BuildContext context,
  String sku, {
  String copiedMessage = StringsSv.skuCopied,
}) async {
  await Clipboard.setData(ClipboardData(text: sku));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(copiedMessage)),
    );
  }
}

class _TotalHeader extends StatelessWidget {
  const _TotalHeader({required this.summary});

  final OrderPriceSummary summary;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        BauhausSpacing.lg,
        BauhausSpacing.lg,
        BauhausSpacing.lg,
        BauhausSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${StringsSv.orderTotalExVat}: '
            '${formatSekExVat(summary.totalExVat)}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          if (summary.skippedLineCount > 0)
            Text(
              StringsSv.orderPriceSkipped(summary.skippedLineCount),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: BauhausColors.muted,
                  ),
            ),
        ],
      ),
    );
  }
}

/// Förklarar var raderna kommer ifrån – fliken har kundvagnsikon och badge,
/// men listan räknas fram och är inget man fyller på.
class _OrderExplainer extends StatelessWidget {
  const _OrderExplainer();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: BauhausColors.canvas,
      padding: const EdgeInsets.symmetric(
        horizontal: BauhausSpacing.md,
        vertical: BauhausSpacing.xs,
      ),
      child: Text(
        StringsSv.orderExplainer,
        style: const TextStyle(fontSize: 12, color: BauhausColors.muted),
      ),
    );
  }
}
