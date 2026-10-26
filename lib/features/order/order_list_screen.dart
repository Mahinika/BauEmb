import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import '../../strings_sv.dart';
import 'order_lines_sheet.dart';

class OrderListScreen extends ConsumerWidget {
  const OrderListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final linesAsync = ref.watch(orderLinesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text(StringsSv.toOrder)),
      body: linesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('${StringsSv.errorPrefix}$e')),
        data: (lines) {
          if (lines.isEmpty) {
            return const Center(child: Text(StringsSv.nothingToOrder));
          }
          return OrderLinesSheet(lines: lines);
        },
      ),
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
