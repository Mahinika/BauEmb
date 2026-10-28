import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/article_price.dart';
import '../../domain/inventory_math.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../sheet/sheet_table.dart';

class OrderLinesSheet extends ConsumerWidget {
  const OrderLinesSheet({
    super.key,
    required this.lines,
    this.readOnly = false,
  });

  final List<OrderLineView> lines;
  final bool readOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(teamMembersProvider).asData?.value ?? const [];
    final memberNames = {for (final m in members) m.uid: m.displayName};

    return SheetTable(
      rowCount: lines.length,
      rowHeight: readOnly ? 56 : 72,
      frozenLabel: StringsSv.name,
      frozenWidth: 168,
      columns: const [
        SheetColumn(label: StringsSv.sku, width: 96),
        SheetColumn(label: StringsSv.quantity, width: 132, align: TextAlign.right),
        SheetColumn(label: StringsSv.lineTotal, width: 96, align: TextAlign.right),
      ],
      frozenCell: (context, row) {
        final line = lines[row];
        final article = line.article.article;
        if (readOnly) {
          return SheetText(article.name);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SheetText(article.name, maxLines: 1),
            TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () async {
                final uid =
                    ref.read(authUserProvider).asData?.value?.uid ?? '';
                await ref.read(articleRepositoryProvider).markOrdered(
                      article.id,
                      orderedBy: uid,
                    );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      StringsSv.orderedByLabel(
                        memberNames[uid] ?? uid,
                        _shortDate(DateTime.now()),
                      ),
                    ),
                  ),
                );
              },
              child: const Text(StringsSv.markOrdered),
            ),
          ],
        );
      },
      cellBuilder: (context, row, column) {
        final line = lines[row];
        final article = line.article.article;
        final unit = line.article.unit;
        final qty = line.suggestion.quantityToOrder;
        final lineTotal = orderLineTotalExVat(
          unitPriceExVat: article.unitPriceExVat,
          priceUnitLabel: article.priceUnitLabel,
          quantityToOrder: qty,
          orderUnit: unit,
          piecesPerPallet: article.piecesPerPallet,
        );
        return switch (column) {
          0 => SheetText(article.sku, muted: true),
          1 => SheetText(
              formatOrderQuantityLabel(
                quantity: qty,
                unit: unit,
                piecesPerPallet: article.piecesPerPallet,
              ),
              align: TextAlign.right,
              tabular: true,
              maxLines: 3,
            ),
          _ => Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SheetText(
                  lineTotal == null ? '–' : formatSekExVat(lineTotal),
                  align: TextAlign.right,
                  tabular: true,
                ),
                SheetText(
                  formatPriceColumn(
                    unitPriceExVat: article.unitPriceExVat,
                    priceUnitLabel: article.priceUnitLabel,
                  ),
                  align: TextAlign.right,
                  tabular: true,
                  muted: true,
                  maxLines: 2,
                ),
              ],
            ),
        };
      },
    );
  }
}

String _shortDate(DateTime value) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${value.year}-${two(value.month)}-${two(value.day)}';
}
