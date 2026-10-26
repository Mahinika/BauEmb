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
import '../sheet/sheet_table.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(bootstrapProvider);
    final articlesAsync = ref.watch(filteredArticlesProvider);
    final filter = ref.watch(supplierFilterProvider);
    final searchQuery = ref.watch(articleSearchQueryProvider);
    final onlyToOrder = ref.watch(onlyToOrderFilterProvider);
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
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: SearchBar(
              hintText: StringsSv.searchArticles,
              leading: const Icon(Icons.search),
              trailing: searchQuery.isEmpty
                  ? null
                  : [
                      IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () =>
                            ref.read(articleSearchQueryProvider.notifier).state =
                                '',
                      ),
                    ],
              onChanged: (value) =>
                  ref.read(articleSearchQueryProvider.notifier).state = value,
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                ...SupplierFilter.values.map((f) {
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
                }),
                FilterChip(
                  label: const Text(StringsSv.filterToOrder),
                  selected: onlyToOrder,
                  onSelected: (selected) => ref
                      .read(onlyToOrderFilterProvider.notifier)
                      .state = selected,
                ),
              ],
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
                return SheetTable(
                  rowCount: articles.length,
                  frozenLabel: StringsSv.name,
                  frozenWidth: 168,
                  onRowTap: (row) {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ArticleDetailScreen(
                          articleId: articles[row].article.id,
                        ),
                      ),
                    );
                  },
                  columns: const [
                    SheetColumn(label: StringsSv.sku, width: 112),
                    SheetColumn(label: StringsSv.supplier, width: 112),
                    SheetColumn(label: StringsSv.target, width: 120),
                    SheetColumn(label: StringsSv.latest, width: 120),
                    SheetColumn(label: StringsSv.deviation, width: 120),
                  ],
                  frozenCell: (context, row) {
                    final a = articles[row].article;
                    if (!a.manualOrder) return SheetText(a.name);
                    return Row(
                      children: [
                        Icon(
                          Icons.shopping_cart_outlined,
                          size: 16,
                          color: Colors.orange.shade800,
                        ),
                        const SizedBox(width: 4),
                        Expanded(child: SheetText(a.name)),
                      ],
                    );
                  },
                  cellBuilder: (context, row, column) {
                    final view = articles[row];
                    final a = view.article;
                    final counted = view.lastCountedQuantity;
                    final delta = inventoryDelta(
                      targetQuantity: a.targetQuantity,
                      countedQuantity: counted,
                    );
                    final status = StockStatus.fromDelta(
                      counted != null ? delta : null,
                    );
                    return switch (column) {
                      0 => SheetText(a.sku),
                      1 => SheetText(view.supplier.labelSv),
                      2 => SheetText(
                          _quantityWithSecondary(
                            a.targetQuantity,
                            view,
                          ),
                        ),
                      3 => SheetText(
                          counted == null
                              ? '–'
                              : _quantityWithSecondary(counted, view),
                        ),
                      _ => SheetText(
                          counted == null
                              ? StringsSv.notCounted
                              : formatDelta(delta, view.unit),
                          color: _statusColor(status),
                        ),
                    };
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

String _quantityWithSecondary(double quantity, ArticleView view) {
  final main = formatQuantity(quantity, view.unit);
  final secondary = secondaryPiecesLabel(
    quantity: quantity,
    unit: view.unit,
    piecesPerPallet: view.article.piecesPerPallet,
  );
  if (secondary == null) return main;
  return '$main ($secondary)';
}

Color _statusColor(StockStatus status) => switch (status) {
      StockStatus.ok => Colors.green.shade700,
      StockStatus.under => Colors.orange.shade800,
      StockStatus.over => Colors.blue.shade700,
      StockStatus.unknown => Colors.grey,
    };
