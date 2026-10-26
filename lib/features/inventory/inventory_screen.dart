import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/inventory_math.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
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

  @override
  void initState() {
    super.initState();
    _initSession();
  }

  Future<void> _initSession() async {
    final invRepo = ref.read(inventoryRepositoryProvider);
    var session = await invRepo.activeSession();
    session ??= await invRepo.startSession();
    final lines = await invRepo.linesForSession(session.id);
    setState(() {
      _sessionId = session!.id;
      _counts
        ..clear()
        ..addAll(lines);
      _starting = false;
    });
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

  Future<void> _finish() async {
    final sessionId = _sessionId;
    if (sessionId == null) return;
    await ref.read(inventoryRepositoryProvider).completeSession(sessionId);
    ref.invalidate(activeSessionProvider);
    ref.invalidate(articlesProvider);
    if (!mounted) return;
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
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final articlesAsync = ref.watch(filteredArticlesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(StringsSv.invent),
        actions: [
          TextButton(
            onPressed: _finish,
            child: const Text(StringsSv.finishInventory),
          ),
        ],
      ),
      body: articlesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Fel: $e')),
        data: (articles) {
          if (articles.isEmpty) {
            return const Center(child: Text(StringsSv.noArticles));
          }
          return ListView.builder(
            itemCount: articles.length,
            itemBuilder: (context, index) {
              final view = articles[index];
              final a = view.article;
              final current = _counts[a.id] ?? view.lastCountedQuantity ?? 0;
              final delta = inventoryDelta(
                targetQuantity: a.targetQuantity,
                countedQuantity: current,
              );
              final secondary = secondaryPiecesLabel(
                quantity: current,
                unit: view.unit,
                piecesPerPallet: a.piecesPerPallet,
              );

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        a.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${view.supplier.labelSv} · ${a.sku}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${StringsSv.target}: ${formatQuantity(a.targetQuantity, view.unit)}',
                      ),
                      if (secondary != null) Text(secondary),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton.filledTonal(
                            iconSize: 32,
                            onPressed: () => _adjust(a.id, current - 1),
                            icon: const Icon(Icons.remove),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              formatQuantity(current, view.unit),
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                          IconButton.filledTonal(
                            iconSize: 32,
                            onPressed: () => _adjust(a.id, current + 1),
                            icon: const Icon(Icons.add),
                          ),
                        ],
                      ),
                      Text(
                        formatDelta(delta, view.unit),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: delta == 0
                              ? Colors.green.shade700
                              : delta < 0
                                  ? Colors.orange.shade800
                                  : Colors.blue.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _adjust(String articleId, double newValue) {
    final clamped = newValue < 0 ? 0.0 : newValue;
    setState(() => _counts[articleId] = clamped);
    _persist(articleId, clamped);
  }
}
