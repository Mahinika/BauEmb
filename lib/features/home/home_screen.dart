import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/article_repository.dart';
import '../../data/user_message.dart';
import '../../data/backup/backup_export.dart';
import '../../domain/inventory_math.dart';
import '../../domain/inventory_status.dart';
import '../../domain/inventory_unit.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_chrome.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';
import '../../theme/stock_status_ui.dart';
import '../auth/sign_out_flow.dart';
import '../article/article_detail_screen.dart';
import '../article/article_edit_screen.dart';
import '../catalog/article_list_empty_states.dart';
import '../catalog/article_search_field.dart';
import '../catalog/import_screen.dart';
import '../catalog/refresh_pieces_per_pallet_screen.dart';
import '../catalog/refresh_prices_screen.dart';
import '../history/history_screen.dart';
import '../settings/lead_times_screen.dart';
import '../team/team_setup_screen.dart';
import '../trash/trash_screen.dart';
import 'article_cards.dart';
import 'article_reorder_screen.dart';
import 'quick_count_sheet.dart';
import '../../domain/article_price.dart';
import '../sheet/sheet_table.dart';
import 'sync_notice_banner.dart';

enum _HomeCol { sku, deviation, target, latest, price, supplier }

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final articlesAsync = ref.watch(homeFilteredArticlesProvider);
    final catalogAsync = ref.watch(articlesProvider);
    final filter = ref.watch(supplierFilterProvider);
    final searchQuery = ref.watch(homeSearchQueryProvider);
    final onlyToOrder = ref.watch(onlyToOrderFilterProvider);
    final onlyOrderNow = ref.watch(onlyOrderNowFilterProvider);
    final orderNowCount = ref.watch(restockForecastsProvider).maybeWhen(
          data: (forecasts) =>
              forecasts.values.where((forecast) => forecast.orderNow).length,
          orElse: () => 0,
        );
    final session = ref.watch(activeSessionProvider).asData?.value;
    final catalogCount = catalogAsync.maybeWhen(
      data: (list) => list.length,
      orElse: () => 0,
    );
    final orderCount = ref.watch(orderLinesProvider).maybeWhen(
          data: (lines) => lines.length,
          orElse: () => 0,
        );
    final useCards = prefersCards(ref, MediaQuery.sizeOf(context).width);

    return Scaffold(
      appBar: BauhausAppBar(
        title: const Text(StringsSv.appTitle),
        actions: [
          IconButton(
            tooltip: useCards ? StringsSv.viewTable : StringsSv.viewCards,
            icon: Icon(
              useCards ? Icons.table_rows_outlined : Icons.view_agenda_outlined,
            ),
            onPressed: () => toggleCardView(ref, useCards),
          ),
          PopupMenuButton<String>(
            tooltip: StringsSv.more,
            onSelected: (value) {
              switch (value) {
                case 'import':
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ImportScreen(),
                    ),
                  );
                case 'refreshPpp':
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          const RefreshPiecesPerPalletScreen(),
                    ),
                  );
                case 'refreshPrices':
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const RefreshPricesScreen(),
                    ),
                  );
                case 'team':
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const TeamScreen(),
                    ),
                  );
                case 'history':
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const HistoryScreen(),
                    ),
                  );
                case 'reorder':
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ArticleReorderScreen(),
                    ),
                  );
                case 'leadTimes':
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LeadTimesScreen(),
                    ),
                  );
                case 'trash':
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const TrashScreen(),
                    ),
                  );
                case 'sync':
                  _runManualSync(context, ref);
                case 'export':
                  _exportBackup(context, ref);
                case 'signout':
                  confirmSignOut(context, ref);
              }
            },
            itemBuilder: (context) {
              final items = <PopupMenuEntry<String>>[
                PopupMenuItem(
                  value: 'import',
                  child: ListTile(
                    leading: Icon(Icons.upload_file),
                    title: Text(StringsSv.importCatalog),
                    contentPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                PopupMenuItem(
                  value: 'refreshPpp',
                  child: ListTile(
                    leading: const Icon(Icons.layers_outlined),
                    title: const Text(StringsSv.refreshPiecesPerPalletTitle),
                    contentPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                PopupMenuItem(
                  value: 'refreshPrices',
                  child: ListTile(
                    leading: const Icon(Icons.payments_outlined),
                    title: const Text(StringsSv.refreshPricesTitle),
                    contentPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: 'team',
                  child: ListTile(
                    leading: const Icon(Icons.groups_outlined),
                    title: const Text(StringsSv.teamMenu),
                    contentPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                PopupMenuItem(
                  value: 'history',
                  child: ListTile(
                    leading: const Icon(Icons.history),
                    title: const Text(StringsSv.historyTitle),
                    contentPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                PopupMenuItem(
                  value: 'reorder',
                  child: ListTile(
                    leading: const Icon(Icons.reorder),
                    title: const Text(StringsSv.reorderArticles),
                    contentPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                PopupMenuItem(
                  value: 'leadTimes',
                  child: ListTile(
                    leading: const Icon(Icons.local_shipping_outlined),
                    title: const Text(StringsSv.leadTimesTitle),
                    contentPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                PopupMenuItem(
                  value: 'trash',
                  child: ListTile(
                    leading: const Icon(Icons.delete_outline),
                    title: const Text(StringsSv.trashTitle),
                    contentPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: 'sync',
                  child: ListTile(
                    leading: const Icon(Icons.sync),
                    title: const Text(StringsSv.syncNow),
                    contentPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                PopupMenuItem(
                  value: 'export',
                  child: ListTile(
                    leading: const Icon(Icons.backup_outlined),
                    title: const Text(StringsSv.exportBackup),
                    contentPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ];
              if (ref.watch(authRequiredProvider)) {
                final email = ref.watch(authUserProvider).asData?.value?.email;
                items.add(
                  PopupMenuItem(
                    value: 'signout',
                    child: ListTile(
                      leading: const Icon(Icons.logout),
                      title: Text(StringsSv.signOut),
                      subtitle: email == null ? null : Text(email),
                      contentPadding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                );
              }
              return items;
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const ArticleEditScreen(),
          ),
        ),
        tooltip: StringsSv.addArticle,
        child: const Icon(Icons.add),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SyncNoticeBanner(),
          if (session != null)
            InkWell(
              onTap: () => ref.read(shellTabProvider.notifier).state = 1,
              child: const BauhausAlertBand(
                icon: Icons.playlist_add_check,
                text: StringsSv.activeSession,
              ),
            ),
          BauhausListToolbar(
            children: [
              ArticleSearchField(query: homeSearchQueryProvider),
              const SizedBox(height: BauhausSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ...SupplierFilter.values.map((f) {
                      final selected = filter == f;
                      return Padding(
                        padding:
                            const EdgeInsets.only(right: BauhausSpacing.sm),
                        child: FilterChip(
                          label: Text(f.label),
                          selected: selected,
                          showCheckmark: false,
                          onSelected: (_) => ref
                              .read(supplierFilterProvider.notifier)
                              .state = f,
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
                    const SizedBox(width: BauhausSpacing.sm),
                    FilterChip(
                      label: Text(
                        orderNowCount > 0
                            ? StringsSv.filterOrderNowWithCount(orderNowCount)
                            : StringsSv.filterOrderNow,
                      ),
                      selected: onlyOrderNow,
                      showCheckmark: false,
                      onSelected: (selected) => ref
                          .read(onlyOrderNowFilterProvider.notifier)
                          .state = selected,
                    ),
                  ],
                ),
              ),
              if (catalogCount > 0) ...[
                const SizedBox(height: BauhausSpacing.sm),
                BauhausStatChip(
                  label: StringsSv.listSummary(catalogCount, orderCount),
                ),
              ],
            ],
          ),
          Expanded(
            child: articlesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => BauhausErrorState(
                error: e,
                onRetry: () {
                  ref.invalidate(bootstrapProvider);
                  ref.invalidate(articlesProvider);
                },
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
                if (useCards) {
                  return ArticleCards(
                    articles: articles,
                    onTap: (view) => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ArticleDetailScreen(
                          articleId: view.article.id,
                        ),
                      ),
                    ),
                    onQuickCount: session == null
                        ? null
                        : (view) => showQuickCountSheet(context, view),
                  );
                }
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final showSupplier = filter == SupplierFilter.all;
                    final kinds = [
                      _HomeCol.sku,
                      _HomeCol.deviation,
                      _HomeCol.target,
                      _HomeCol.latest,
                      _HomeCol.price,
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
                      rowStatus: (row) {
                        final view = articles[row];
                        final counted = view.lastCountedQuantity;
                        final delta = inventoryDelta(
                          targetQuantity: view.article.targetQuantity,
                          countedQuantity: counted,
                        );
                        if (counted == null) return StockStatus.unknown;
                        return StockStatus.fromDelta(delta);
                      },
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
                        final view = articles[row];
                        final a = view.article;
                        final ppp = a.piecesPerPallet;
                        final subtitle = ppp != null &&
                                view.unit == InventoryUnit.pallet
                            ? StringsSv.piecesPerPalletShort(ppp)
                            : null;
                        Widget nameCell;
                        if (!a.manualOrder) {
                          nameCell = SheetText(a.name);
                        } else {
                          nameCell = Row(
                            children: [
                              Icon(
                                Icons.shopping_cart_outlined,
                                size: 16,
                                color: BauhausColors.statusUnder,
                              ),
                              const SizedBox(width: BauhausSpacing.xs),
                              Expanded(child: SheetText(a.name)),
                            ],
                          );
                        }
                        if (subtitle == null) return nameCell;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            nameCell,
                            SheetText(subtitle, muted: true, maxLines: 1),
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
    );
  }
}

double _colWidth(_HomeCol kind) => switch (kind) {
      _HomeCol.sku => 90,
      _HomeCol.deviation => 108,
      _HomeCol.target => 76,
      _HomeCol.latest => 76,
      _HomeCol.price => 108,
      _HomeCol.supplier => 92,
    };

String _colLabel(_HomeCol kind) => switch (kind) {
      _HomeCol.sku => StringsSv.sku,
      _HomeCol.deviation => StringsSv.deviation,
      _HomeCol.target => StringsSv.target,
      _HomeCol.latest => StringsSv.latest,
      _HomeCol.price => StringsSv.price,
      _HomeCol.supplier => StringsSv.supplier,
    };

TextAlign _colAlign(_HomeCol kind) => switch (kind) {
      _HomeCol.target ||
      _HomeCol.latest ||
      _HomeCol.deviation ||
      _HomeCol.price =>
        TextAlign.right,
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
    _HomeCol.sku => SheetText(a.sku, muted: true),
    _HomeCol.supplier => SheetText(view.supplier.labelSv),
    _HomeCol.target => SheetText(
        formatQuantity(a.targetQuantity, view.unit),
        align: TextAlign.right,
        tabular: true,
      ),
    _HomeCol.latest => SheetText(
        counted == null ? '–' : formatQuantity(counted, view.unit),
        align: TextAlign.right,
        tabular: true,
      ),
    _HomeCol.deviation => SheetText(
        deviationLabel(
          counted: counted != null,
          delta: counted != null ? delta : null,
          unit: view.unit,
          status: status,
        ),
        align: TextAlign.right,
        color: stockStatusColor(status),
        emphasis: true,
        tabular: true,
      ),
    _HomeCol.price => SheetText(
        formatPriceColumn(
          unitPriceExVat: a.unitPriceExVat,
          priceUnitLabel: a.priceUnitLabel,
        ),
        align: TextAlign.right,
        muted: a.unitPriceExVat == null,
        tabular: true,
        maxLines: 2,
      ),
  };
}

Future<void> _runManualSync(BuildContext context, WidgetRef ref) async {
  // Invalidate first: `manualSyncProvider` caches its completed future, so
  // without this the second tap would report success without syncing.
  ref.invalidate(manualSyncProvider);
  try {
    await ref.read(manualSyncProvider.future);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(StringsSv.syncSuccess)),
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(userMessage(e))),
    );
  }
}

Future<void> _exportBackup(BuildContext context, WidgetRef ref) async {
  try {
    await BackupExportService(ref.read(databaseProvider)).shareJsonBackup();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(StringsSv.exportBackupDone)),
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(userMessage(e))),
    );
  }
}
