import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/article_repository.dart';
import '../../data/user_message.dart';
import '../../domain/inventory_math.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_theme.dart';
import '../inventory/quantity_field.dart';

/// Snabb registrering av en artikel direkt från artikellistan, utan att byta
/// flik. Kräver en pågående inventering.
Future<void> showQuickCountSheet(BuildContext context, ArticleView view) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => QuickCountSheet(view: view),
  );
}

class QuickCountSheet extends ConsumerStatefulWidget {
  const QuickCountSheet({super.key, required this.view});

  final ArticleView view;

  @override
  ConsumerState<QuickCountSheet> createState() => _QuickCountSheetState();
}

class _QuickCountSheetState extends ConsumerState<QuickCountSheet> {
  bool _touched = false;
  double? _value;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final article = view.article;
    final unit = view.unit;
    final counts = ref.watch(activeSessionCountsProvider).asData?.value ??
        const <String, double>{};
    final current = counts[article.id];
    // Innan användaren rör fältet gäller den räknade mängden i sessionen.
    final effective = _touched ? _value : current;
    final lastCount = view.lastCountedQuantity;
    final details = [
      '${StringsSv.target} ${formatQuantity(article.targetQuantity, unit)}',
      if (lastCount != null)
        '${StringsSv.latest} ${formatQuantity(lastCount, unit)}',
    ].join(' · ');

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(BauhausSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                StringsSv.quickCountTitle.toUpperCase(),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: BauhausColors.muted,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
              ),
              const SizedBox(height: BauhausSpacing.xs),
              Text(
                article.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                details,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: BauhausColors.muted,
                ),
              ),
              const SizedBox(height: BauhausSpacing.md),
              QuantityField(
                key: ValueKey(article.id),
                unit: unit,
                initial: current,
                lastCount: lastCount,
                autofocus: true,
                onChanged: (value) => setState(() {
                  _touched = true;
                  _value = value;
                }),
                onSubmitted: () => _save(effective),
              ),
              const SizedBox(height: BauhausSpacing.md),
              Row(
                children: [
                  if (current != null) ...[
                    OutlinedButton(
                      onPressed: _saving ? null : () => _save(null),
                      child: const Text(StringsSv.clear),
                    ),
                    const SizedBox(width: BauhausSpacing.sm),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving ? null : () => _save(effective),
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text(StringsSv.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save(double? value) async {
    final session = ref.read(activeSessionProvider).asData?.value;
    if (session == null) return;
    final article = widget.view.article;
    final unit = widget.view.unit;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    final repo = ref.read(inventoryRepositoryProvider);
    try {
      if (value == null) {
        await repo.deleteLine(sessionId: session.id, articleId: article.id);
      } else {
        await repo.upsertLine(
          sessionId: session.id,
          articleId: article.id,
          countedQuantity: value,
        );
      }
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            value == null
                ? StringsSv.countCleared(article.name)
                : StringsSv.countSaved(
                    article.name,
                    formatQuantity(value, unit),
                  ),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(userMessage(error))));
    }
  }
}
