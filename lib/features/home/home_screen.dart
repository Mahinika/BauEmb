import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/article_repository.dart';
import '../../domain/inventory_math.dart';
import '../../domain/inventory_status.dart';
import '../../domain/inventory_unit.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_chrome.dart';
import '../auth/sign_out_flow.dart';
import '../article/article_detail_screen.dart';
import '../article/article_edit_screen.dart';
import '../catalog/article_list_empty_states.dart';
import '../catalog/article_search_field.dart';
import '../catalog/box_finder_screen.dart';
import '../catalog/import_screen.dart';
import '../inventory/inventory_screen.dart';
import '../order/order_list_screen.dart';
import '../sheet/sheet_table.dart';
import 'sync_notice_banner.dart';

enum _HomeCol { sku, deviation, target, latest, supplier }

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(bootstrapProvider);
    final articlesAsync = ref.watch(homeFilteredArticlesProvider);
    final catalogAsync = ref.watch(articlesProvider);
    final filter = ref.watch(supplierFilterProvider);
    final searchQuery = ref.watch(homeSearchQueryProvider);
    final onlyToOrder = ref.watch(onlyToOrderFilterProvider);
    final session = ref.watch(activeSessionProvider).asData?.value;
    final orderCount = ref.watch(orderLinesProvider).maybeWhen(
          data: (lines) => lines.length,
          orElse: () => 0,
        );

    return Scaffold(
      appBar: BauhausAppBar(
        title: const Text(StringsSv.appTitle),
        actions: [
          IconButton(
            tooltip: StringsSv.toOrder,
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
          ),
          IconButton(
            tooltip: StringsSv.boxFinderTitle,
            icon: const Icon(Icons.straighten_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const BoxFinderScreen(),
              ),
            ),
          ),
          IconButton(
            tooltip: StringsSv.addArticle,
            icon: const Icon(Icons.add),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ArticleEditScreen(),
              ),
            ),
          ),
          IconButton(
            tooltip: StringsSv.importCatalog,
            icon: const Icon(Icons.upload_file),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ImportScreen()),
            ),
          ),
          if (ref.watch(authRequiredProvider)) const _SignOutButton(),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SyncNoticeBanner(),
          if (session != null)
            const BauhausAlertBand(
              icon: Icons.playlist_add_check,
              text: StringsSv.activeSession,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: ArticleSearchField(query: homeSearchQueryProvider),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Theme.of(context).dividerColor),
              ),
            ),
            child: SingleChildScrollView(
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
                      showCheckmark: false,
                      onSelected: (_) =>
                          ref.read(supplierFilterProvider.notifier).state = f,
                    ),
                  );
                }),
                FilterChip(
                  label: const Text(StringsSv.filterToOrder),
                  selected: onlyToOrder,
                  showCheckmark: false,
                  onSelected: (selected) => ref
                      .read(onlyToOrderFilterProvider.notifier)
                      .state = selected,
                ),
              ],
            ),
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
                  final catalogEmpty = catalogAsync.maybeWhen(
                    data: (list) => list.isEmpty,
                    orElse: () => false,
                  );
                  final filtersActive = articleListFiltersActive(
                    searchQuery: searchQuery,
                    supplierFilter: filter,
                    onlyToOrder: onlyToOrder,
                  );
                  if (catalogEmpty || !filtersActive) {
                    return const CatalogEmptyState();
                  }
                  return const FilteredEmptyState();
                }
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final showSupplier = filter == SupplierFilter.all;
                    final kinds = [
                      _HomeCol.sku,
                      _HomeCol.deviation,
                      _HomeCol.target,
                      _HomeCol.latest,
                      if (showSupplier) _HomeCol.supplier,
                    ];
                    final fixed = kinds.fold<double>(
                      0,
                      (sum, kind) => sum + _colWidth(kind),
                    );
                    final nameWidth = math.max(
                      120.0,
                      constraints.maxWidth - fixed,
                    );
                    return SheetTable(
                      rowCount: articles.length,
                      frozenLabel: StringsSv.name,
                      frozenWidth: nameWidth,
                      onRowTap: (row) {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ArticleDetailScreen(
                              articleId: articles[row].article.id,
                            ),
                          ),
                        );
                      },
                      columns: [
                        for (final kind in kinds)
                          SheetColumn(
                            label: _colLabel(kind),
                            width: _colWidth(kind),
                            align: _colAlign(kind),
                          ),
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
                        return _homeCell(articles[row], kinds[column]);
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Theme.of(context).dividerColor),
          ),
        ),
        child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const InventoryScreen()),
            ),
            icon: const Icon(Icons.checklist),
            label: Text(
              session == null ? StringsSv.invent : StringsSv.continueInventory,
            ),
          ),
        ),
        ),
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

double _colWidth(_HomeCol kind) => switch (kind) {
      _HomeCol.sku => 90,
      _HomeCol.deviation => 108,
      _HomeCol.target => 76,
      _HomeCol.latest => 76,
      _HomeCol.supplier => 92,
    };

String _colLabel(_HomeCol kind) => switch (kind) {
      _HomeCol.sku => StringsSv.sku,
      _HomeCol.deviation => StringsSv.deviation,
      _HomeCol.target => StringsSv.target,
      _HomeCol.latest => StringsSv.latest,
      _HomeCol.supplier => StringsSv.supplier,
    };

TextAlign _colAlign(_HomeCol kind) => switch (kind) {
      _HomeCol.target || _HomeCol.latest || _HomeCol.deviation => TextAlign.right,
      _ => TextAlign.left,
    };

Widget _homeCell(ArticleView view, _HomeCol kind) {
  final a = view.article;
  final counted = view.lastCountedQuantity;
  final delta = inventoryDelta(
    targetQuantity: a.targetQuantity,
    countedQuantity: counted,
  );
  final status = StockStatus.fromDelta(counted != null ? delta : null);
  return switch (kind) {
    _HomeCol.sku => SheetText(a.sku),
    _HomeCol.supplier => SheetText(view.supplier.labelSv),
    _HomeCol.target => SheetText(
        formatQuantity(a.targetQuantity, view.unit),
        align: TextAlign.right,
      ),
    _HomeCol.latest => SheetText(
        counted == null ? '–' : formatQuantity(counted, view.unit),
        align: TextAlign.right,
      ),
    _HomeCol.deviation => SheetText(
        _deviationLabel(
          counted: counted != null,
          delta: delta,
          unit: view.unit,
          status: status,
        ),
        align: TextAlign.right,
        color: _statusColor(status),
      ),
  };
}

String _deviationLabel({
  required bool counted,
  required double delta,
  required InventoryUnit unit,
  required StockStatus status,
}) {
  if (!counted) return '–';
  final mark = switch (status) {
    StockStatus.ok => '=',
    StockStatus.under => '↓',
    StockStatus.over => '↑',
    StockStatus.unknown => '–',
  };
  return '$mark ${formatDelta(delta, unit)}';
}

Color _statusColor(StockStatus status) => switch (status) {
      StockStatus.ok => Colors.green.shade700,
      StockStatus.under => Colors.orange.shade800,
      StockStatus.over => Colors.blue.shade700,
      StockStatus.unknown => Colors.grey,
    };
