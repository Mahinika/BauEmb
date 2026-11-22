import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import '../../domain/article_price.dart';
import '../../domain/inventory_math.dart';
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
      frozenLabel: StringsSv.name,
      frozenWidth: 168,
      columns: const [
        SheetColumn(label: StringsSv.sku, width: 112),
        SheetColumn(label: StringsSv.supplier, width: 96),
        SheetColumn(label: StringsSv.quantity, width: 88, align: TextAlign.right),
        SheetColumn(label: StringsSv.price, width: 100, align: TextAlign.right),
        SheetColumn(label: StringsSv.lineTotal, width: 100, align: TextAlign.right),
        SheetColumn(label: StringsSv.markOrdered, width: 120),
      ],
      frozenCell: (context, row) =>
          SheetText(lines[row].article.article.name),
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
          0 => SheetText(article.sku),
          1 => SheetText(line.article.supplier.labelSv),
          2 => SheetText(
              formatQuantity(qty, unit),
              align: TextAlign.right,
              tabular: true,
            ),
          3 => SheetText(
              formatPriceColumn(
                unitPriceExVat: article.unitPriceExVat,
                priceUnitLabel: article.priceUnitLabel,
              ),
              align: TextAlign.right,
              tabular: true,
              maxLines: 2,
            ),
          4 => SheetText(
              lineTotal == null ? '–' : formatSekExVat(lineTotal),
              align: TextAlign.right,
              tabular: true,
            ),
          _ => readOnly
              ? const SizedBox.shrink()
              : TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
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
        };
      },
    );
  }
}

String _shortDate(DateTime value) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${value.year}-${two(value.month)}-${two(value.day)}';
}
