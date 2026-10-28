import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/article_price.dart';
import '../../providers/providers.dart';
import '../../theme/bauhaus_theme.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_widgets.dart';
import 'order_lines_sheet.dart';

class OrderListScreen extends ConsumerWidget {
  const OrderListScreen({super.key, this.embeddedInShell = false});

  final bool embeddedInShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final linesAsync = ref.watch(orderLinesProvider);

    return Scaffold(
      appBar: BauhausAppBar(
        title: const Text(StringsSv.toOrder),
        automaticallyImplyLeading: !embeddedInShell,
        actions: [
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
          if (lines.isEmpty) {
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
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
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
                      '${StringsSv.orderTotalExVat}: ${formatSekExVat(summary.totalExVat)}',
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
              ),
              Expanded(child: OrderLinesSheet(lines: lines)),
            ],
          );
        },
      ),
    );
  }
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
