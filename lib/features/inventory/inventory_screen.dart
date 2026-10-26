import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/inventory_math.dart';
import '../../domain/inventory_unit.dart';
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

  Future<void> _clear(String articleId) async {
    final sessionId = _sessionId;
    if (sessionId == null) return;
    await ref.read(inventoryRepositoryProvider).deleteLine(
          sessionId: sessionId,
          articleId: articleId,
        );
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
              final current = _counts[a.id];
              final delta = current == null
                  ? null
                  : inventoryDelta(
                      targetQuantity: a.targetQuantity,
                      countedQuantity: current,
                    );
              final secondary = current == null
                  ? null
                  : secondaryPiecesLabel(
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
                      const SizedBox(height: 8),
                      _QuantityField(
                        key: ValueKey(a.id),
                        unit: view.unit,
                        initial: current,
                        onChanged: (value) async {
                          if (value == null) {
                            final previous = _counts[a.id];
                            setState(() => _counts.remove(a.id));
                            try {
                              await _clear(a.id);
                            } catch (e) {
                              if (!context.mounted) return;
                              setState(() {
                                if (previous != null) _counts[a.id] = previous;
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('$e')),
                              );
                            }
                            return;
                          }
                          setState(() => _counts[a.id] = value);
                          _persist(a.id, value);
                        },
                      ),
                      if (delta != null)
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

}

class _QuantityField extends StatefulWidget {
  const _QuantityField({
    super.key,
    required this.unit,
    required this.initial,
    required this.onChanged,
  });

  final InventoryUnit unit;
  final double? initial;
  final ValueChanged<double?> onChanged;

  @override
  State<_QuantityField> createState() => _QuantityFieldState();
}

class _QuantityFieldState extends State<_QuantityField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _format(widget.initial));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.headlineSmall,
      decoration: InputDecoration(
        hintText: 'Antal',
        suffixText: widget.unit.labelSv,
        border: const OutlineInputBorder(),
      ),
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
