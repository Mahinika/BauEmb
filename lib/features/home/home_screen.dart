import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/article_repository.dart';
import '../../data/sync/cloud_sync.dart';
import '../../data/user_message.dart';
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
import '../article/article_detail_screen.dart';
import '../article/article_edit_screen.dart';
import '../catalog/article_list_empty_states.dart';
import '../catalog/article_search_field.dart';
import '../settings/settings_screen.dart';
import 'article_cards.dart';
import 'location_edit_dialog.dart';
import 'quick_count_sheet.dart';
import 'target_edit_dialog.dart';
import '../../domain/article_price.dart';
import '../../domain/article_search.dart';
import '../sheet/sheet_table.dart';
import 'sync_notice_banner.dart';

enum _HomeCol { sku, location, deviation, target, latest, price, supplier }

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// Fäller ihop sökfält och filter när listan scrollas nedåt, så att fler
  /// artiklar syns, och fäller ut dem igen högst upp.
  bool _toolbarCollapsed = false;

  bool _handleScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    final pixels = notification.metrics.pixels;
    bool? next;
    if (pixels <= 8) {
      next = false;
    } else if (notification is ScrollUpdateNotification) {
      final delta = notification.scrollDelta ?? 0;
      if (delta > 0 && pixels > 40) next = true;
      if (delta < 0 && pixels < 40) next = false;
    }
    if (next != null && next != _toolbarCollapsed) {
      setState(() => _toolbarCollapsed = next!);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final articlesAsync = ref.watch(homeFilteredArticlesProvider);
    final catalogAsync = ref.watch(articlesProvider);
    final filter = ref.watch(supplierFilterProvider);
    final searchQuery = ref.watch(homeSearchQueryProvider);
    final onlyToOrder = ref.watch(onlyToOrderFilterProvider);
    final onlyOrderNow = ref.watch(onlyOrderNowFilterProvider);
    final onlyCountSoon = ref.watch(onlyCountSoonFilterProvider);
    final countSoonCount =
        (ref.watch(countSoonArticleIdsProvider) ?? const <String>{}).length;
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
    // Under mål räknas på senaste inventeringen, så siffran betyder samma sak
    // som de röda avvikelserna i listan.
    final belowTargetCount = catalogAsync.maybeWhen(
      data: (list) => list
          .where(
            (view) =>
                view.lastCountedQuantity != null &&
                view.lastCountedQuantity! < view.article.targetQuantity,
          )
          .length,
      orElse: () => 0,
    );
    final useCards = prefersCards(ref, MediaQuery.sizeOf(context).width);
    // Flera filter samtidigt är svårt att reda ut – då erbjuds en väg tillbaka.
    final activeFilters = [
      searchQuery.trim().isNotEmpty,
      filter != SupplierFilter.all,
      onlyToOrder,
      onlyOrderNow,
      onlyCountSoon,
      ref.watch(lowestCountedFirstProvider),
    ].where((active) => active).length;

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
          IconButton(
            tooltip: StringsSv.settingsTitle,
            icon: const Icon(Icons.more_vert),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SettingsScreen(),
              ),
            ),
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
      body: NotificationListener<ScrollNotification>(
        onNotification: _handleScroll,
        child: Column(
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
          AnimatedSize(
            duration: const Duration(milliseconds: 160),
            alignment: Alignment.topCenter,
            child: _toolbarCollapsed
                ? const SizedBox(width: double.infinity)
                : BauhausListToolbar(
            children: [
              ArticleSearchField(query: homeSearchQueryProvider),
              const SizedBox(height: BauhausSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (activeFilters >= 2)
                      Padding(
                        padding:
                            const EdgeInsets.only(right: BauhausSpacing.sm),
                        child: ActionChip(
                          avatar: const Icon(Icons.filter_alt_off, size: 18),
                          label: const Text(StringsSv.clearAllFilters),
                          onPressed: () => clearArticleListFilters(ref),
                        ),
                      ),
                    // De filter som säger vad som behöver göras ligger först –
                    // annars hamnar de utanför skärmkanten på en telefon.
                    if (countSoonCount > 0)
                      Padding(
                        padding:
                            const EdgeInsets.only(right: BauhausSpacing.sm),
                        child: FilterChip(
                          label: Text(
                            StringsSv.filterCountSoonWithCount(countSoonCount),
                          ),
                          selected: onlyCountSoon,
                          showCheckmark: false,
                          onSelected: (selected) => ref
                              .read(onlyCountSoonFilterProvider.notifier)
                              .state = selected,
                        ),
                      ),
                    if (orderNowCount > 0 || onlyOrderNow)
                      Padding(
                        padding:
                            const EdgeInsets.only(right: BauhausSpacing.sm),
                        child: FilterChip(
                          label: Text(
                            orderNowCount > 0
                                ? StringsSv.filterOrderNowWithCount(
                                    orderNowCount,
                                  )
                                : StringsSv.filterOrderNow,
                          ),
                          selected: onlyOrderNow,
                          showCheckmark: false,
                          onSelected: (selected) => ref
                              .read(onlyOrderNowFilterProvider.notifier)
                              .state = selected,
                        ),
                      ),
                    Padding(
                      padding:
                          const EdgeInsets.only(right: BauhausSpacing.sm),
                      child: FilterChip(
                        label: const Text(StringsSv.filterToOrder),
                        selected: onlyToOrder,
                        showCheckmark: false,
                        onSelected: (selected) => ref
                            .read(onlyToOrderFilterProvider.notifier)
                            .state = selected,
                      ),
                    ),
                    Padding(
                      padding:
                          const EdgeInsets.only(right: BauhausSpacing.sm),
                      child: FilterChip(
                        label: const Text(StringsSv.sortLowestFirst),
                        selected: ref.watch(lowestCountedFirstProvider),
                        showCheckmark: false,
                        onSelected: (selected) => ref
                            .read(lowestCountedFirstProvider.notifier)
                            .state = selected,
                      ),
                    ),
                    // Leverantörsvalet ligger sist: "Alla" är grundläget och
                    // visas bara när ett annat val gjorts, som väg tillbaka.
                    ...SupplierFilter.values
                        .where(
                          (f) =>
                              f != SupplierFilter.all ||
                              filter != SupplierFilter.all,
                        )
                        .map((f) {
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
                  ],
                ),
              ),
              if (catalogCount > 0) ...[
                const SizedBox(height: BauhausSpacing.sm),
                BauhausStatChip(
                  label: StringsSv.overviewSummary(
                    catalogCount,
                    belowTargetCount,
                    orderNowCount,
                  ),
                ),
              ],
            ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _pullToRefresh(context, ref),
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
                      onlyOrderNow: onlyOrderNow,
                      onlyCountSoon: onlyCountSoon,
                      lowestCountedFirst:
                          ref.watch(lowestCountedFirstProvider),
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
                      onEditLocation: (view) =>
                          showLocationEditor(context, ref, view.article),
                      onEditTarget: (view) =>
                          showTargetEditor(context, ref, view),
                    );
                  }
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final showSupplier = filter == SupplierFilter.all;
                      final showLocation = articles.any(
                        (view) => articleLocation(view.article.notes) != null,
                      );
                      final kinds = [
                        _HomeCol.sku,
                        if (showLocation) _HomeCol.location,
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
          ),
        ],
      ),
      ),
    );
  }
}

/// Drar ner för att synka – samma väg som bandets "Synka nu", men med tummen
/// där man redan är. Utan konto läses bara den lokala databasen om.
Future<void> _pullToRefresh(BuildContext context, WidgetRef ref) async {
  final cloud = ref.read(cloudSyncProvider);
  try {
    if (cloud != null) {
      await cloud.pullAndMerge(ref.read(databaseProvider));
      ref.read(syncNoticeProvider).value = null;
    }
    ref.invalidate(bootstrapProvider);
    ref.invalidate(articlesProvider);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          cloud == null ? StringsSv.syncOffline : StringsSv.syncSuccess,
        ),
      ),
    );
  } on CloudSyncException catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(e.message)),
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(userMessage(e))),
    );
  }
}

double _colWidth(_HomeCol kind) => switch (kind) {
      _HomeCol.sku => 90,
      _HomeCol.location => 72,
      _HomeCol.deviation => 108,
      _HomeCol.target => 76,
      _HomeCol.latest => 76,
      _HomeCol.price => 108,
      _HomeCol.supplier => 92,
    };

String _colLabel(_HomeCol kind) => switch (kind) {
      _HomeCol.sku => StringsSv.sku,
      _HomeCol.location => StringsSv.locationLabel,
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
    _HomeCol.location => SheetText(
        articleLocation(a.notes) ?? '–',
        muted: true,
      ),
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
