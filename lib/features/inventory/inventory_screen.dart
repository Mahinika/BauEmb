import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/article_repository.dart';
import '../../data/database/database.dart';
import '../../data/inventory_repository.dart';
import '../../data/user_message.dart';
import '../../domain/article_search.dart';
import '../../domain/inventory_math.dart';
import '../../domain/inventory_status.dart';
import '../../domain/inventory_unit.dart';
import '../../domain/shelf_groups.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';
import '../../theme/stock_status_ui.dart';
import '../catalog/article_list_empty_states.dart';
import '../catalog/article_search_field.dart';
import '../sheet/sheet_table.dart';
import 'count_cards.dart';
import 'count_priority_list.dart';
import 'inventory_summary_screen.dart';
import 'quantity_field.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  String? _sessionId;
  bool _loading = true;
  bool _starting = false;
  final Map<String, double> _counts = {};
  final Map<String, FocusNode> _countFocusNodes = {};
  List<String> _lastFocusArticleIds = const [];

  /// Coalesces keystrokes: one write per article per [_persistDebounce].
  static const _persistDebounce = Duration(milliseconds: 450);
  final Map<String, Timer> _persistTimers = {};
  final Map<String, ({double? value, double? previous, Article article})>
      _pendingWrites = {};

  /// Används av "Nästa oräknade": rader utanför skärmen är inte byggda, så
  /// listan måste scrollas innan fokus kan sättas.
  final ValueNotifier<int?> _scrollToRow = ValueNotifier<int?>(null);

  /// Sant när sökfält och filter är ihopfällda medan listan scrollas.
  bool _toolbarCollapsed = false;

  /// Senast rörda artikel, så "Nästa hylla" vet vilken hylla man står på.
  String? _lastArticleId;

  /// Serializes local + remote writes so a slow "1" can never land after "12".
  Future<void> _writeQueue = Future<void>.value();

  /// Last value that reached the database, used to roll the UI back when a
  /// write fails. `null` means "no row stored".
  final Map<String, ({double? value})> _savedWrites = {};

  @override
  void initState() {
    super.initState();
    ref.listenManual(activeSessionProvider, (previous, next) {
      final session = next.asData?.value;
      final prevSession = previous?.asData?.value;
      if (session == null) {
        if (prevSession != null) {
          setState(() {
            _sessionId = null;
            _counts.clear();
            _loading = false;
          });
        } else {
          setState(() => _loading = false);
        }
        return;
      }
      if (_sessionId != session.id) {
        setState(() {
          _sessionId = session.id;
          _loading = false;
        });
      }
    }, fireImmediately: true);
    ref.listenManual(activeSessionCountsProvider, (previous, next) {
      final remote = next.asData?.value;
      if (remote == null || !mounted) return;
      setState(() {
        for (final entry in remote.entries) {
          final focused = _countFocusNodes[entry.key]?.hasFocus ?? false;
          if (focused) continue;
          _counts[entry.key] = entry.value;
        }
        for (final id in _counts.keys.toList()) {
          if (!remote.containsKey(id)) _counts.remove(id);
        }
      });
    }, fireImmediately: true);
    ref.listenManual(
      inventoryFilteredArticlesProvider,
      (_, next) {
        next.whenData(_syncFocusNodesIfNeeded);
      },
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _flushPendingWrites();
    _scrollToRow.dispose();
    for (final node in _countFocusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  /// Writes whatever is still waiting for its debounce window. Called when
  /// leaving the screen so a count typed and immediately followed by a tab
  /// switch is not lost.
  void _flushPendingWrites() {
    for (final entry in _persistTimers.entries) {
      entry.value.cancel();
    }
    _persistTimers.clear();
    if (_pendingWrites.isEmpty) return;
    // Resolve the dependencies now: this runs from dispose(), and `ref` must
    // not be touched once the queued futures start running.
    final repo = ref.read(inventoryRepositoryProvider);
    final sessionId = _sessionId;
    final pending =
        Map<String, ({double? value, double? previous, Article article})>.from(
      _pendingWrites,
    );
    _pendingWrites.clear();
    for (final entry in pending.entries) {
      unawaited(
        _enqueueWrite(
          repo: repo,
          sessionId: sessionId,
          articleId: entry.key,
          value: entry.value.value,
        ),
      );
    }
  }

  Future<void> _startSession() async {
    setState(() => _starting = true);
    try {
      final session = await ref.read(inventoryRepositoryProvider).startSession();
      if (!mounted) return;
      setState(() {
        _sessionId = session.id;
        _counts.clear();
        _starting = false;
      });
      ref.invalidate(activeSessionProvider);
    } catch (e) {
      if (!mounted) return;
      setState(() => _starting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(userMessage(e))),
      );
    }
  }

  /// Fäller ihop sökfält och filter när listan scrollas nedåt, så att fler
  /// artiklar syns, och fäller ut dem igen högst upp.
  bool _handleScrollNotification(ScrollNotification notification) {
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

  void _syncFocusNodesIfNeeded(List<ArticleView> articles) {
    final ids = articles.map((a) => a.article.id).toList();
    if (listEquals(ids, _lastFocusArticleIds)) return;
    _lastFocusArticleIds = ids;
    _syncFocusNodes(articles);
  }

  void _syncFocusNodes(List<ArticleView> articles) {
    final ids = articles.map((a) => a.article.id).toSet();
    for (final id in ids) {
      _countFocusNodes.putIfAbsent(id, FocusNode.new);
    }
    for (final id in _countFocusNodes.keys.toList()) {
      if (!ids.contains(id)) {
        _countFocusNodes.remove(id)?.dispose();
      }
    }
  }

  /// Applies the value optimistically and schedules the actual write.
  ///
  /// Typing goes through here on every keystroke, so the write is debounced and
  /// only the latest value per article is persisted.
  void _onCount(Article article, double? value) {
    if (!mounted) return;
    final articleId = article.id;
    _lastArticleId = articleId;
    final previous = _counts[articleId];
    setState(() {
      if (value == null) {
        _counts.remove(articleId);
      } else {
        _counts[articleId] = value;
      }
    });
    _pendingWrites[articleId] = (
      value: value,
      previous: previous,
      article: article,
    );
    _persistTimers.remove(articleId)?.cancel();
    _persistTimers[articleId] = Timer(_persistDebounce, () {
      _persistTimers.remove(articleId);
      final pending = _pendingWrites.remove(articleId);
      if (pending == null) return;
      unawaited(
        _enqueueWrite(
          repo: ref.read(inventoryRepositoryProvider),
          sessionId: _sessionId,
          articleId: articleId,
          value: pending.value,
        ),
      );
      _showUndoBar(
        pending.article,
        value: pending.value,
        previous: pending.previous,
      );
    });
  }

  /// Kort bekräftelse med ångra, så ett feltryck med handskar går att backa.
  void _showUndoBar(
    Article article, {
    required double? value,
    required double? previous,
  }) {
    if (!mounted) return;
    final unit = InventoryUnit.tryParse(article.unit) ?? InventoryUnit.piece;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        content: Text(
          value == null
              ? StringsSv.countCleared(article.name)
              : StringsSv.countSaved(
                  article.name,
                  formatQuantity(value, unit),
                ),
        ),
        action: SnackBarAction(
          label: StringsSv.undo,
          onPressed: () => _onCount(article, previous),
        ),
      ),
    );
  }

  /// Hoppar till första oräknade artikeln i den aktuella vyn.
  void _focusNextUncounted(List<ArticleView> articles) {
    final id = firstUncountedArticleId(articles, _counts);
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(StringsSv.allCounted)),
      );
      return;
    }
    _focusRow(articles.indexWhere((v) => v.article.id == id), id);
  }

  void _focusRow(int row, String articleId) {
    if (row < 0) return;
    _lastArticleId = articleId;
    _scrollToRow.value = row;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _countFocusNodes[articleId]?.requestFocus();
    });
  }

  Future<void> _enqueueWrite({
    required InventoryRepository repo,
    required String? sessionId,
    required String articleId,
    required double? value,
  }) {
    final task = _writeQueue.then((_) async {
      await _persist(
        repo: repo,
        sessionId: sessionId,
        articleId: articleId,
        value: value,
      );
      _savedWrites[articleId] = (value: value);
    });
    // Keep the chain alive when a write fails; the failure is reported below.
    _writeQueue = task.then((_) {}, onError: (_) {});
    return task.then(
      (_) {},
      onError: (Object error) {
        if (!mounted) return;
        final hasNewerWrite = _pendingWrites.containsKey(articleId) ||
            _persistTimers.containsKey(articleId);
        if (!hasNewerWrite) {
          final saved = _savedWrites[articleId]?.value;
          setState(() {
            if (saved == null) {
              _counts.remove(articleId);
            } else {
              _counts[articleId] = saved;
            }
          });
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(userMessage(error))),
        );
      },
    );
  }

  Future<void> _persist({
    required InventoryRepository repo,
    required String? sessionId,
    required String articleId,
    required double? value,
  }) async {
    if (sessionId == null) return;
    if (value == null) {
      await repo.deleteLine(sessionId: sessionId, articleId: articleId);
      return;
    }
    await repo.upsertLine(
      sessionId: sessionId,
      articleId: articleId,
      countedQuantity: value,
    );
  }

  /// Hoppar till första oräknade artikeln på nästa hylla, så att lagret kan
  /// betas av hylla för hylla i stället för att scrolla genom allt.
  void _focusNextShelf(List<ArticleView> articles) {
    final groups = shelfGroupsFor(
      articleCount: articles.length,
      locationOf: (index) => articleLocation(articles[index].article.notes),
      unplacedLabel: StringsSv.shelfNoLocation,
    );
    if (groups.isEmpty) {
      // Allt ligger på samma hylla – då är "nästa oräknade" rätt hjälp.
      _focusNextUncounted(articles);
      return;
    }

    final currentShelf = _shelfOf(articles, _lastArticleId);
    var startIndex = currentShelf == null
        ? 0
        : groups.indexWhere((group) => group.shelf == currentShelf) + 1;
    if (startIndex < 0) startIndex = 0;

    for (var i = startIndex; i < groups.length; i++) {
      final group = groups[i];
      for (final index in group.articleIndexes) {
        final id = articles[index].article.id;
        if (_counts.containsKey(id)) continue;
        _focusRow(index, id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(StringsSv.shelfJumpedTo(group.shelf))),
        );
        return;
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(StringsSv.shelfAllDone)),
    );
  }

  /// Hyllan som en artikel ligger på, eller null när den inte syns i listan.
  String? _shelfOf(List<ArticleView> articles, String? articleId) {
    if (articleId == null) return null;
    for (final view in articles) {
      if (view.article.id != articleId) continue;
      final location = articleLocation(view.article.notes)?.trim();
      return (location == null || location.isEmpty)
          ? StringsSv.shelfNoLocation
          : location;
    }
    return null;
  }

  void _focusNextCount(List<ArticleView> articles, int row) {
    final next = row + 1;
    if (next >= articles.length) return;
    // Scrolla först: raden är ofta inte byggd ännu, och då tar fokus ingenstans.
    _focusRow(next, articles[next].article.id);
  }

  Future<void> _finish() async {
    final sessionId = _sessionId;
    if (sessionId == null) return;
    if (_counts.isEmpty) {
      await showBauhausConfirmDialog(
        context: context,
        title: StringsSv.finishInventoryEmptyTitle,
        message: StringsSv.finishInventoryEmptyBody,
        confirmLabel: StringsSv.ok,
        cancelLabel: StringsSv.cancel,
      );
      return;
    }
    final total = ref.read(articlesProvider).asData?.value.length ?? 0;
    if (_counts.length < total) {
      final confirmed = await showBauhausConfirmDialog(
        context: context,
        title: StringsSv.finishInventoryUncountedTitle,
        message: StringsSv.finishInventoryUncountedBody,
        confirmLabel: StringsSv.finishAnyway,
        cancelLabel: StringsSv.cancel,
      );
      if (confirmed != true || !mounted) return;
    }
    try {
      await ref.read(inventoryRepositoryProvider).completeSession(sessionId);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${StringsSv.syncSaveFailed} $e')),
      );
      return;
    }
    if (!mounted) return;
    ref.invalidate(activeSessionProvider);
    ref.invalidate(articlesProvider);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InventorySummaryScreen(sessionId: sessionId),
      ),
    );
    if (!mounted) return;
    setState(() {
      _sessionId = null;
      _counts.clear();
    });
  }

  /// Startar en inventering och hoppar direkt till en artikel, så att den
  /// översta raden i "Borde inventeras snart" går att räkna med ett tryck.
  Future<void> _startSessionAt(String articleId) async {
    await _startSession();
    if (!mounted || _sessionId == null) return;
    final articles = ref.read(inventoryFilteredArticlesProvider).asData?.value ??
        const <ArticleView>[];
    final index = articles.indexWhere((view) => view.article.id == articleId);
    if (index < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _focusRow(index, articleId);
    });
  }

  Future<void> _cancelSession() async {
    final sessionId = _sessionId;
    if (sessionId == null) return;
    final confirmed = await showBauhausConfirmDialog(
      context: context,
      title: StringsSv.cancelInventoryConfirmTitle,
      message: StringsSv.cancelInventoryConfirmBody,
      confirmLabel: StringsSv.cancelInventory,
      cancelLabel: StringsSv.cancel,
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(inventoryRepositoryProvider).cancelSession(sessionId);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${StringsSv.syncSaveFailed} $e')),
      );
      return;
    }
    if (!mounted) return;
    ref.invalidate(activeSessionProvider);
    ref.invalidate(articlesProvider);
    setState(() {
      _sessionId = null;
      _counts.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        appBar: BauhausAppBar(
          title: Text(StringsSv.invent),
          automaticallyImplyLeading: false,
        ),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_sessionId == null) {
      return Scaffold(
        appBar: const BauhausAppBar(
          title: Text(StringsSv.invent),
          automaticallyImplyLeading: false,
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                BauhausSpacing.md,
                BauhausSpacing.md,
                BauhausSpacing.md,
                BauhausSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    StringsSv.startInventoryIntro,
                    style: const TextStyle(
                      color: BauhausColors.muted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: BauhausSpacing.sm),
                  FilledButton(
                    onPressed: _starting ? null : _startSession,
                    child: _starting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(StringsSv.startInventory),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            const BauhausSectionHeader(
              label: StringsSv.countPriorityTitle,
              trailing: StringsSv.countPriorityOrder,
            ),
            Expanded(child: CountPriorityList(onPick: _startSessionAt)),
          ],
        ),
      );
    }

    final articlesAsync = ref.watch(inventoryFilteredArticlesProvider);
    final filteredArticles =
        articlesAsync.asData?.value ?? const <ArticleView>[];
    final catalogAsync = ref.watch(articlesProvider);
    final searchQuery = ref.watch(inventorySearchQueryProvider);
    final totalArticles = catalogAsync.maybeWhen(
      data: (list) => list.length,
      orElse: () => 0,
    );
    final countedInSession = _counts.length;
    final useCards = prefersCards(ref, MediaQuery.sizeOf(context).width);
    final shelfGroups = shelfGroupsFor(
      articleCount: filteredArticles.length,
      locationOf: (index) =>
          articleLocation(filteredArticles[index].article.notes),
      unplacedLabel: StringsSv.shelfNoLocation,
    );
    bool isCounted(int index) =>
        _counts.containsKey(filteredArticles[index].article.id);
    final shelvesLeft = shelfGroups
        .where((group) => !group.isDone(isCounted))
        .length;

    return Scaffold(
      appBar: BauhausAppBar(
        title: const Text(StringsSv.invent),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: useCards ? StringsSv.viewTable : StringsSv.viewCards,
            icon: Icon(
              useCards ? Icons.table_rows_outlined : Icons.view_agenda_outlined,
            ),
            onPressed: () => toggleCardView(ref, useCards),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (totalArticles > 0)
            LinearProgressIndicator(
              value: countedInSession / totalArticles,
              minHeight: 3,
              backgroundColor: BauhausColors.canvas,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              BauhausSpacing.md,
              BauhausSpacing.xs,
              BauhausSpacing.sm,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        StringsSv.countedProgress(
                          countedInSession,
                          totalArticles,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: BauhausColors.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                      ),
                    ),
                    if (shelvesLeft > 0)
                      Text(
                        StringsSv.shelvesLeft(shelvesLeft),
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: BauhausColors.muted,
                            ),
                      ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        onPressed: shelvesLeft == 0
                            ? null
                            : () => _focusNextShelf(filteredArticles),
                        icon: const Icon(Icons.layers_outlined, size: 20),
                        label: const Text(StringsSv.nextShelf),
                      ),
                    ),
                    Expanded(
                      child: TextButton.icon(
                        onPressed: filteredArticles.isEmpty
                            ? null
                            : () => _focusNextUncounted(filteredArticles),
                        icon: const Icon(Icons.keyboard_tab, size: 20),
                        label: const Text(StringsSv.nextUncounted),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 160),
            alignment: Alignment.topCenter,
            child: _toolbarCollapsed
                ? const SizedBox(width: double.infinity)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          BauhausSpacing.md,
                          BauhausSpacing.sm,
                          BauhausSpacing.md,
                          0,
                        ),
                        child: ArticleSearchField(
                          query: inventorySearchQueryProvider,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          BauhausSpacing.md,
                          BauhausSpacing.xs,
                          BauhausSpacing.md,
                          0,
                        ),
                        child: Wrap(
                          spacing: BauhausSpacing.sm,
                          runSpacing: BauhausSpacing.xs,
                          children: [
                            FilterChip(
                              label: const Text(StringsSv.filterUncounted),
                              selected: ref.watch(onlyUncountedFilterProvider),
                              showCheckmark: false,
                              onSelected: (selected) => ref
                                  .read(onlyUncountedFilterProvider.notifier)
                                  .state = selected,
                            ),
                            FilterChip(
                              label:
                                  const Text(StringsSv.filterBelowTarget),
                              selected:
                                  ref.watch(onlyBelowTargetFilterProvider),
                              showCheckmark: false,
                              onSelected: (selected) => ref
                                  .read(onlyBelowTargetFilterProvider.notifier)
                                  .state = selected,
                            ),
                            FilterChip(
                              label: const Text(StringsSv.shelfOrderChip),
                              selected: ref.watch(shelfOrderProvider),
                              showCheckmark: false,
                              onSelected: (selected) => ref
                                  .read(shelfOrderProvider.notifier)
                                  .state = selected,
                            ),
                            FilterChip(
                              label: const Text(StringsSv.sortLowestFirst),
                              selected: ref.watch(lowestCountedFirstProvider) &&
                                  !ref.watch(shelfOrderProvider),
                              showCheckmark: false,
                              onSelected: (selected) => ref
                                  .read(lowestCountedFirstProvider.notifier)
                                  .state = selected,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: _handleScrollNotification,
              child: articlesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => BauhausErrorState(error: e),
                data: (articles) {
                  if (articles.isEmpty) {
                    final catalogEmpty = catalogAsync.maybeWhen(
                      data: (list) => list.isEmpty,
                      orElse: () => false,
                    );
                    final filtersActive = searchQuery.trim().isNotEmpty;
                    if (catalogEmpty || !filtersActive) {
                      return const CatalogEmptyState();
                    }
                    return const FilteredEmptyState();
                  }
                  if (useCards) {
                    return CountCards(
                      articles: articles,
                      counts: _counts,
                      focusNodes: _countFocusNodes,
                      scrollToRow: _scrollToRow,
                      onTap: (row) =>
                          _countFocusNodes[articles[row].article.id]
                              ?.requestFocus(),
                      onChanged: (article, value) => _onCount(article, value),
                      onSubmitted: (row) => _focusNextCount(articles, row),
                    );
                  }
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      const skuWidth = 90.0;
                      // Rymmer 48 dp knappar på varje sida av fältet.
                      const countedWidth = 176.0;
                      const deviationWidth = 108.0;
                      const targetWidth = 76.0;
                      const fixed =
                          skuWidth + countedWidth + deviationWidth + targetWidth;
                      final nameWidth = math.max(
                        120.0,
                        constraints.maxWidth - fixed,
                      );
                      return SheetTable(
                        rowCount: articles.length,
                        rowHeight: 64,
                        frozenLabel: StringsSv.name,
                        frozenWidth: nameWidth,
                        scrollToRow: _scrollToRow,
                        onRowTap: (row) {
                          final view = articles[row];
                          _countFocusNodes[view.article.id]?.requestFocus();
                        },
                        rowStatus: (row) {
                          final view = articles[row];
                          final current = _counts[view.article.id];
                          if (current == null) return StockStatus.unknown;
                          final delta = inventoryDelta(
                            targetQuantity: view.article.targetQuantity,
                            countedQuantity: current,
                          );
                          return StockStatus.fromDelta(delta);
                        },
                        columns: const [
                          SheetColumn(label: StringsSv.sku, width: skuWidth),
                          SheetColumn(
                            label: StringsSv.counted,
                            width: countedWidth,
                            align: TextAlign.right,
                          ),
                          SheetColumn(
                            label: StringsSv.deviation,
                            width: deviationWidth,
                            align: TextAlign.right,
                          ),
                          SheetColumn(
                            label: StringsSv.target,
                            width: targetWidth,
                            align: TextAlign.right,
                          ),
                        ],
                        frozenCell: (context, row) =>
                            SheetText(articles[row].article.name),
                        cellBuilder: (context, row, column) {
                          final view = articles[row];
                          final a = view.article;
                          final current = _counts[a.id];
                          final delta = current == null
                              ? null
                              : inventoryDelta(
                                  targetQuantity: a.targetQuantity,
                                  countedQuantity: current,
                                );
                          final status = StockStatus.fromDelta(delta);
                          return switch (column) {
                            0 => SheetText(a.sku, muted: true),
                            1 => QuantityField(
                                key: ValueKey(a.id),
                                focusNode: _countFocusNodes[a.id],
                                unit: view.unit,
                                initial: current,
                                lastCount: view.lastCountedQuantity,
                                onChanged: (value) => _onCount(a, value),
                                onSubmitted: () =>
                                    _focusNextCount(articles, row),
                              ),
                            2 => SheetText(
                                deviationLabel(
                                  counted: current != null,
                                  delta: delta,
                                  unit: view.unit,
                                  status: status,
                                ),
                                align: TextAlign.right,
                                color: stockStatusColor(status),
                                emphasis: true,
                                tabular: true,
                              ),
                            _ => SheetText(
                                formatQuantity(a.targetQuantity, view.unit),
                                align: TextAlign.right,
                                tabular: true,
                              ),
                          };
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
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Theme.of(context).dividerColor),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              BauhausSpacing.md,
              BauhausSpacing.sm,
              BauhausSpacing.md,
              BauhausSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _cancelSession,
                    child: const Text(StringsSv.cancelInventory),
                  ),
                ),
                const SizedBox(width: BauhausSpacing.sm),
                Expanded(
                  child: FilledButton(
                    onPressed: _finish,
                    child: const Text(StringsSv.finishInventory),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
