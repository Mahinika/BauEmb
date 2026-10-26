import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/inventory_math.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../sheet/sheet_table.dart';

class OrderListScreen extends ConsumerWidget {
  const OrderListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final linesAsync = ref.watch(orderLinesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text(StringsSv.toOrder)),
      body: linesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Fel: $e')),
        data: (lines) {
          if (lines.isEmpty) {
            return const Center(child: Text(StringsSv.nothingToOrder));
          }
          return SheetTable(
            rowCount: lines.length,
            frozenLabel: StringsSv.name,
            frozenWidth: 168,
            columns: const [
              SheetColumn(label: StringsSv.sku, width: 112),
              SheetColumn(label: StringsSv.supplier, width: 112),
              SheetColumn(label: StringsSv.quantity, width: 120),
              SheetColumn(label: '', width: 112),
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
        },
      ),
    );
  }
}

class OrderLineTile extends ConsumerWidget {
  const OrderLineTile({super.key, required this.line});

  final OrderLineView line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final article = line.article.article;
    final unit = line.article.unit;
    final qty = line.suggestion.quantityToOrder;
    final secondary = secondaryPiecesLabel(
      quantity: qty,
      unit: unit,
      piecesPerPallet: article.piecesPerPallet,
    );

    return ListTile(
      title: Text(article.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${line.article.supplier.labelSv} · ${article.sku}'),
          Text(
            '${StringsSv.orderThis}: ${formatQuantity(qty, unit)}'
            '${secondary != null ? ' ($secondary)' : ''}',
          ),
          if (line.suggestion.manual) const Text(StringsSv.markedManual),
        ],
      ),
      isThreeLine: true,
      trailing: line.suggestion.manual
          ? TextButton(
              onPressed: () => ref
                  .read(articleRepositoryProvider)
                  .setManualOrder(article.id, false),
              child: const Text(StringsSv.markOrdered),
            )
          : IconButton(
              tooltip: StringsSv.copySku,
              icon: const Icon(Icons.copy),
              onPressed: () => copyOrderSku(context, article.sku),
            ),
      onLongPress: () => copyOrderSku(context, article.sku),
    );
  }
}

Future<void> copyOrderSku(BuildContext context, String sku) async {
  await Clipboard.setData(ClipboardData(text: sku));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(StringsSv.skuCopied)),
    );
  }
}
