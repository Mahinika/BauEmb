import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/article_repository.dart';
import '../../domain/inventory_math.dart';
import '../../domain/inventory_unit.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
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
  bool _starting = true;
  final Map<String, double> _counts = {};
  final Map<String, FocusNode> _countFocusNodes = {};
  List<String> _lastFocusArticleIds = const [];

  @override
  void initState() {
    super.initState();
    _initSession();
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

  Future<void> _initSession() async {
    final invRepo = ref.read(inventoryRepositoryProvider);
    var session = await invRepo.activeSession();
    session ??= await invRepo.startSession();
    final lines = await invRepo.linesForSession(session.id);
    if (!mounted) return;
    setState(() {
      _sessionId = session!.id;
      _counts
        ..clear()
        ..addAll(lines);
      _starting = false;
    });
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
    await ref.read(inventoryRepositoryProvider).completeSession(sessionId);
    if (!mounted) return;
    ref.invalidate(activeSessionProvider);
    ref.invalidate(articlesProvider);
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => InventorySummaryScreen(sessionId: sessionId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_starting) {
      return const Scaffold(
        appBar: BauhausAppBar(title: Text(StringsSv.invent)),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final articlesAsync = ref.watch(inventoryFilteredArticlesProvider);
    final catalogAsync = ref.watch(articlesProvider);
    final searchQuery = ref.watch(inventorySearchQueryProvider);

    return Scaffold(
      appBar: BauhausAppBar(
        title: const Text(StringsSv.invent),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: TextButton(
              onPressed: _finish,
              child: const Text(StringsSv.finishInventory),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: ArticleSearchField(query: inventorySearchQueryProvider),
          ),
          Expanded(
            child: articlesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) =>
                  Center(child: Text('${StringsSv.errorPrefix}$e')),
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
                    const fixed = skuWidth + countedWidth + deviationWidth + targetWidth;
                    final nameWidth = math.max(
                      120.0,
                      constraints.maxWidth - fixed,
                    );
                    return SheetTable(
                  rowCount: articles.length,
                  rowHeight: 64,
                  frozenLabel: StringsSv.name,
                  frozenWidth: nameWidth,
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
                    return switch (column) {
                      0 => SheetText(a.sku),
                      1 => _QuantityField(
                          key: ValueKey(a.id),
                          focusNode: _countFocusNodes[a.id],
                          unit: view.unit,
                          initial: current,
                          onChanged: (value) => _onCount(context, a.id, value),
                          onSubmitted: () => _focusNextCount(articles, row),
                        ),
                      2 => SheetText(
                          delta == null
                              ? '–'
                              : '${delta == 0 ? '=' : delta < 0 ? '↓' : '↑'} ${formatDelta(delta, view.unit)}',
                          align: TextAlign.right,
                          color: delta == null
                              ? Colors.grey
                              : delta == 0
                                  ? Colors.green.shade700
                                  : delta < 0
                                      ? Colors.orange.shade800
                                      : Colors.blue.shade700,
                        ),
                      _ => SheetText(
                          formatQuantity(a.targetQuantity, view.unit),
                          align: TextAlign.right,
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
    );
  }
}

class _QuantityField extends StatefulWidget {
  const _QuantityField({
    super.key,
    required this.unit,
    required this.initial,
    required this.onChanged,
    this.focusNode,
    this.onSubmitted,
  });

  final InventoryUnit unit;
  final double? initial;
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
    return TextField(
      controller: _controller,
      focusNode: widget.focusNode,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      textAlign: TextAlign.right,
      style: Theme.of(context).textTheme.bodyLarge,
      decoration: InputDecoration(
        isDense: true,
        hintText: StringsSv.countedHint,
        suffixText: widget.unit.labelSv,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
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
    );
  }

  String _format(double? value) {
    if (value == null) return '';
    if (value == value.roundToDouble()) return value.round().toString();
    return value.toString();
  }
}
