import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/article_repository.dart';
import '../../domain/inventory_math.dart';
import '../../domain/inventory_status.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../auth/sign_out_flow.dart';
import '../article/article_detail_screen.dart';
import '../article/article_edit_screen.dart';
import '../catalog/import_screen.dart';
import '../inventory/inventory_screen.dart';
import '../order/order_list_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(bootstrapProvider);
    final articlesAsync = ref.watch(filteredArticlesProvider);
    final filter = ref.watch(supplierFilterProvider);
    final sessionAsync = ref.watch(activeSessionProvider);
    final orderCount = ref.watch(orderLinesProvider).maybeWhen(
          data: (lines) => lines.length,
          orElse: () => 0,
        );

    return Scaffold(
      appBar: AppBar(
        title: const Text(StringsSv.appTitle),
        actions: [
          if (ref.watch(authRequiredProvider)) const _SignOutButton(),
          IconButton(
            tooltip: StringsSv.importCatalog,
            icon: const Icon(Icons.upload_file),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ImportScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ValueListenableBuilder<String?>(
            valueListenable: ref.watch(syncNoticeProvider),
            builder: (context, message, _) {
              if (message == null || message.isEmpty) {
                return const SizedBox.shrink();
              }
              return MaterialBanner(
                content: Text(message),
                actions: [
                  TextButton(
                    onPressed: () => ref.read(syncNoticeProvider).value = null,
                    child: const Text(StringsSv.dismiss),
                  ),
                ],
              );
            },
          ),
          sessionAsync.when(
            data: (session) {
              if (session == null) return const SizedBox.shrink();
              return MaterialBanner(
                content: const Text(StringsSv.activeSession),
                leading: const Icon(Icons.inventory_2_outlined),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const InventoryScreen(),
                      ),
                    ),
                    child: const Text(StringsSv.continueInventory),
                  ),
                ],
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: FilledButton.tonalIcon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const OrderListScreen(),
                ),
              ),
              icon: Badge(
                isLabelVisible: orderCount > 0,
                label: Text('$orderCount'),
                child: const Icon(Icons.shopping_cart_outlined),
              ),
              label: const Text(StringsSv.toOrder),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: SupplierFilter.values.map((f) {
                final selected = filter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(f.label),
                    selected: selected,
                    onSelected: (_) =>
                        ref.read(supplierFilterProvider.notifier).state = f,
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: articlesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$e', textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () {
                          ref.invalidate(bootstrapProvider);
                          ref.invalidate(articlesProvider);
                        },
                        child: const Text(StringsSv.tryAgain),
                      ),
                    ],
                  ),
                ),
              ),
              data: (articles) {
                if (articles.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            StringsSv.noArticles,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            StringsSv.noArticlesHint,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const ImportScreen(),
                              ),
                            ),
                            icon: const Icon(Icons.upload_file),
                            label: const Text(StringsSv.importCatalog),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: articles.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final view = articles[index];
                    return _ArticleTile(view: view);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton.extended(
            heroTag: 'add',
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ArticleEditScreen(),
                ),
              );
            },
            icon: const Icon(Icons.add),
            label: const Text(StringsSv.addArticle),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'inv',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const InventoryScreen()),
            ),
            icon: const Icon(Icons.checklist),
            label: const Text(StringsSv.invent),
          ),
        ],
      ),
    );
  }
}

class _SignOutButton extends ConsumerWidget {
  const _SignOutButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final email = ref.watch(authUserProvider).asData?.value?.email;
    return IconButton(
      tooltip: email == null ? StringsSv.signOut : '$email · ${StringsSv.signOut}',
      icon: const Icon(Icons.logout),
      onPressed: () => confirmSignOut(context, ref),
    );
  }
}

class _ArticleTile extends StatelessWidget {
  const _ArticleTile({required this.view});

  final ArticleView view;

  @override
  Widget build(BuildContext context) {
    final a = view.article;
    final delta = inventoryDelta(
      targetQuantity: a.targetQuantity,
      countedQuantity: view.lastCountedQuantity,
    );
    final status = StockStatus.fromDelta(view.lastCountedQuantity != null ? delta : null);
    final statusColor = switch (status) {
      StockStatus.ok => Colors.green.shade700,
      StockStatus.under => Colors.orange.shade800,
      StockStatus.over => Colors.blue.shade700,
      StockStatus.unknown => Colors.grey,
    };

    final secondaryTarget = secondaryPiecesLabel(
      quantity: a.targetQuantity,
      unit: view.unit,
      piecesPerPallet: a.piecesPerPallet,
    );

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: statusColor.withValues(alpha: 0.15),
        child: Icon(_statusIcon(status), color: statusColor, size: 20),
      ),
      title: Text(a.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${view.supplier.labelSv} · ${a.sku}'),
          Text(
            '${StringsSv.target}: ${formatQuantity(a.targetQuantity, view.unit)}'
            '${secondaryTarget != null ? ' ($secondaryTarget)' : ''}',
          ),
          if (view.lastCountedQuantity != null)
            Text(
              '${StringsSv.lastCount}: ${formatQuantity(view.lastCountedQuantity!, view.unit)}'
              ' (${formatDelta(delta, view.unit)})',
            )
          else
            const Text(StringsSv.notCounted),
        ],
      ),
      isThreeLine: true,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ArticleDetailScreen(articleId: a.id),
        ),
      ),
    );
  }

  IconData _statusIcon(StockStatus status) => switch (status) {
        StockStatus.ok => Icons.check,
        StockStatus.under => Icons.arrow_downward,
        StockStatus.over => Icons.arrow_upward,
        StockStatus.unknown => Icons.help_outline,
      };
}
