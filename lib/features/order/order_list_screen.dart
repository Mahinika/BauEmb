import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import 'order_lines_sheet.dart';

class OrderListScreen extends ConsumerWidget {
  const OrderListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final linesAsync = ref.watch(orderLinesProvider);

    return Scaffold(
      appBar: BauhausAppBar(
        title: const Text(StringsSv.toOrder),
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
        error: (e, _) => Center(child: Text('${StringsSv.errorPrefix}$e')),
        data: (lines) {
          if (lines.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shopping_cart_outlined,
                      size: 48,
                      color: BauhausColors.muted,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      StringsSv.nothingToOrder,
                      style: Theme.of(context).textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }
          return OrderLinesSheet(lines: lines);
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
