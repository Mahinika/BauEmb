import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/article_repository.dart';
import '../../domain/inventory_math.dart';
import '../../domain/inventory_status.dart';
import '../../domain/inventory_unit.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';
import '../../theme/stock_status_ui.dart';
import '../catalog/article_list_empty_states.dart';
import '../catalog/article_search_field.dart';
import '../sheet/sheet_table.dart';
import 'inventory_summary_screen.dart';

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
    for (final node in _countFocusNodes.values) {
      node.dispose();
    }
    super.dispose();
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
        SnackBar(content: Text('${StringsSv.syncSaveFailed} $e')),
      );
    }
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

  Future<void> _clear(String articleId) async {
    final sessionId = _sessionId;
    if (sessionId == null) return;
    await ref.read(inventoryRepositoryProvider).deleteLine(
          sessionId: sessionId,
          articleId: articleId,
        );
  }

  Future<void> _onCount(
    BuildContext context,
    String articleId,
    double? value,
  ) async {
    if (value == null) {
      final previous = _counts[articleId];
      setState(() => _counts.remove(articleId));
      try {
        await _clear(articleId);
      } catch (e) {
        if (!context.mounted) return;
        setState(() {
          if (previous != null) _counts[articleId] = previous;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${StringsSv.syncSaveFailed} $e')),
        );
      }
      return;
    }
    final previous = _counts[articleId];
    setState(() => _counts[articleId] = value);
    try {
      await _persist(articleId, value);
    } catch (e) {
      if (!context.mounted) return;
      setState(() {
        if (previous == null) {
          _counts.remove(articleId);
        } else {
          _counts[articleId] = previous;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${StringsSv.syncSaveFailed} $e')),
      );
    }
  }

  Future<void> _persist(String articleId, double value) async {
    final sessionId = _sessionId;
    if (sessionId == null) return;
    await ref.read(inventoryRepositoryProvider).upsertLine(
          sessionId: sessionId,
          articleId: articleId,
          countedQuantity: value,
        );
  }

  void _focusNextCount(List<ArticleView> articles, int row) {
    final next = row + 1;
    if (next >= articles.length) return;
    final id = articles[next].article.id;
    _countFocusNodes[id]?.requestFocus();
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
        body: BauhausEmptyState(
          icon: Icons.checklist,
          title: StringsSv.invent,
          message: StringsSv.startInventoryIntro,
          action: FilledButton(
            onPressed: _starting ? null : _startSession,
            child: _starting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(StringsSv.startInventory),
          ),
        ),
      );
    }

    final articlesAsync = ref.watch(inventoryFilteredArticlesProvider);
    final catalogAsync = ref.watch(articlesProvider);
    final searchQuery = ref.watch(inventorySearchQueryProvider);
    final totalArticles = catalogAsync.maybeWhen(
      data: (list) => list.length,
      orElse: () => 0,
    );
    final countedInSession = _counts.length;

    return Scaffold(
      appBar: const BauhausAppBar(
        title: Text(StringsSv.invent),
        automaticallyImplyLeading: false,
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
              BauhausSpacing.sm,
              BauhausSpacing.md,
              0,
            ),
            child: Text(
              StringsSv.countedProgress(countedInSession, totalArticles),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: BauhausColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              BauhausSpacing.md,
              BauhausSpacing.sm,
              BauhausSpacing.md,
              0,
            ),
            child: ArticleSearchField(query: inventorySearchQueryProvider),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              BauhausSpacing.md,
              BauhausSpacing.sm,
              BauhausSpacing.md,
              0,
            ),
            child: FilterChip(
              label: const Text(StringsSv.filterUncounted),
              selected: ref.watch(onlyUncountedFilterProvider),
              showCheckmark: false,
              onSelected: (selected) => ref
                  .read(onlyUncountedFilterProvider.notifier)
                  .state = selected,
            ),
          ),
          Expanded(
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
                return LayoutBuilder(
                  builder: (context, constraints) {
                    const skuWidth = 90.0;
                    const countedWidth = 148.0;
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
                          1 => _QuantityField(
                              key: ValueKey(a.id),
                              focusNode: _countFocusNodes[a.id],
                              unit: view.unit,
                              initial: current,
                              lastCount: view.lastCountedQuantity,
                              onChanged: (value) =>
                                  _onCount(context, a.id, value),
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

class _QuantityField extends StatefulWidget {
  const _QuantityField({
    super.key,
    required this.unit,
    required this.initial,
    required this.onChanged,
    this.lastCount,
    this.focusNode,
    this.onSubmitted,
  });

  final InventoryUnit unit;
  final double? initial;
  final double? lastCount;
  final ValueChanged<double?> onChanged;
  final FocusNode? focusNode;
  final VoidCallback? onSubmitted;

  @override
  State<_QuantityField> createState() => _QuantityFieldState();
}

class _QuantityFieldState extends State<_QuantityField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _format(widget.initial));
    widget.focusNode?.addListener(_scrollIntoView);
  }

  @override
  void didUpdateWidget(_QuantityField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode?.removeListener(_scrollIntoView);
      widget.focusNode?.addListener(_scrollIntoView);
    }
  }

  @override
  void dispose() {
    widget.focusNode?.removeListener(_scrollIntoView);
    _controller.dispose();
    super.dispose();
  }

  void _scrollIntoView() {
    final node = widget.focusNode;
    if (node == null || !node.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !node.hasFocus) return;
      final target = node.context;
      if (target == null) return;
      Scrollable.ensureVisible(
        target,
        alignment: 0.25,
        duration: const Duration(milliseconds: 200),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          icon: const Icon(Icons.remove, size: 18),
          tooltip: StringsSv.decreaseCount,
          onPressed: () => _bump(-1),
        ),
        Expanded(
          child: TextField(
            controller: _controller,
            focusNode: widget.focusNode,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
            textAlign: TextAlign.right,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
            decoration: InputDecoration(
              isDense: true,
              hintText: widget.lastCount == null
                  ? StringsSv.countedHint
                  : _format(widget.lastCount),
              suffixText: widget.unit.labelSv,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: BauhausSpacing.sm,
                vertical: BauhausSpacing.sm,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BauhausRadius.sm,
                borderSide:
                    const BorderSide(color: BauhausColors.red, width: 2),
              ),
            ),
            onSubmitted: (_) => widget.onSubmitted?.call(),
            onChanged: (raw) {
              final trimmed = raw.trim();
              if (trimmed.isEmpty) {
                widget.onChanged(null);
                return;
              }
              final value = double.tryParse(trimmed.replaceAll(',', '.'));
              if (value == null || value < 0) return;
              widget.onChanged(value);
            },
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          icon: const Icon(Icons.add, size: 18),
          tooltip: StringsSv.increaseCount,
          onPressed: () => _bump(1),
        ),
      ],
    );
  }

  void _bump(num delta) {
    final current =
        double.tryParse(_controller.text.replaceAll(',', '.')) ??
            widget.initial ??
            widget.lastCount ??
            0;
    final next = (current + delta).clamp(0, double.infinity);
    final asDouble = next.toDouble();
    _controller.text = _format(asDouble);
    widget.onChanged(asDouble);
  }

  String _format(double? value) {
    if (value == null) return '';
    if (value == value.roundToDouble()) return value.round().toString();
    return value.toString();
  }
}
