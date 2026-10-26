import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/inventory_math.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../sheet/sheet_table.dart';
import 'order_list_screen.dart';

class OrderLinesSheet extends ConsumerWidget {
  const OrderLinesSheet({super.key, required this.lines});

  final List<OrderLineView> lines;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SheetTable(
      rowCount: lines.length,
      frozenLabel: StringsSv.name,
      frozenWidth: 168,
      columns: const [
        SheetColumn(label: StringsSv.sku, width: 112),
        SheetColumn(label: StringsSv.supplier, width: 112),
        SheetColumn(label: StringsSv.quantity, width: 120),
        SheetColumn(label: StringsSv.copyColumn, width: 112),
      ],
      frozenCell: (context, row) =>
          SheetText(lines[row].article.article.name),
      cellBuilder: (context, row, column) {
        final line = lines[row];
        final article = line.article.article;
        final unit = line.article.unit;
        final qty = line.suggestion.quantityToOrder;
        return switch (column) {
          0 => SheetText(article.sku),
          1 => SheetText(line.article.supplier.labelSv),
          2 => SheetText(formatQuantity(qty, unit)),
          _ => line.suggestion.manual
              ? TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => ref
                      .read(articleRepositoryProvider)
                      .setManualOrder(article.id, false),
                  child: const Text(StringsSv.markOrdered),
                )
              : IconButton(
                  tooltip: StringsSv.copySku,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  icon: const Icon(Icons.copy, size: 20),
                  onPressed: () => copyOrderSku(context, article.sku),
                ),
        };
      },
    );
  }
}
