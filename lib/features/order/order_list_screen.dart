import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/inventory_math.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';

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
          return ListView.separated(
            itemCount: lines.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) =>
                OrderLineTile(line: lines[index]),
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
              onPressed: () => _copySku(context, article.sku),
            ),
      onLongPress: () => _copySku(context, article.sku),
    );
  }

  Future<void> _copySku(BuildContext context, String sku) async {
    await Clipboard.setData(ClipboardData(text: sku));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(StringsSv.skuCopied)),
      );
    }
  }
}
