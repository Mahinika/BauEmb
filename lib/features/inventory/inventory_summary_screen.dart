import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/inventory_math.dart';
import '../../domain/inventory_status.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';

class InventorySummaryScreen extends ConsumerWidget {
  const InventorySummaryScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final future = ref
        .read(inventoryRepositoryProvider)
        .summaryForSession(sessionId);

    return Scaffold(
      appBar: AppBar(title: const Text(StringsSv.summary)),
      body: FutureBuilder(
        future: future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final lines = snapshot.data!;
          final deviations =
              lines.where((l) => l.status != StockStatus.ok).toList();

          if (deviations.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle, color: Colors.green.shade600, size: 64),
                  const SizedBox(height: 16),
                  Text(
                    StringsSv.allOk,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                StringsSv.deviations,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ...deviations.map((line) {
                final unit = line.unit;
                final secondary = secondaryPiecesLabel(
                  quantity: line.delta.abs(),
                  unit: unit,
                  piecesPerPallet: line.article.piecesPerPallet,
                );
                return ListTile(
                  leading: Icon(
                    line.status == StockStatus.under
                        ? Icons.arrow_downward
                        : Icons.arrow_upward,
                    color: line.status == StockStatus.under
                        ? Colors.orange.shade800
                        : Colors.blue.shade700,
                  ),
                  title: Text(line.article.name),
                  subtitle: Text(line.article.sku),
                  trailing: Text(
                    formatDelta(line.delta, unit) +
                        (secondary != null ? '\n($secondary)' : ''),
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                );
              }),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            child: const Text('Tillbaka till översikt'),
          ),
        ),
      ),
    );
  }
}
