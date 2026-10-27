import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/article_repository.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';

class RefreshPiecesPerPalletScreen extends ConsumerStatefulWidget {
  const RefreshPiecesPerPalletScreen({super.key});

  @override
  ConsumerState<RefreshPiecesPerPalletScreen> createState() =>
      _RefreshPiecesPerPalletScreenState();
}

class _RefreshPiecesPerPalletScreenState
    extends ConsumerState<RefreshPiecesPerPalletScreen> {
  var _running = false;
  var _cancel = false;
  int _done = 0;
  int _updated = 0;
  int _unchanged = 0;
  int _failed = 0;
  String? _summary;

  List<ArticleView> _missing(List<ArticleView> all) {
    return all
        .where((view) => view.article.piecesPerPallet == null)
        .toList();
  }

  Future<void> _runAll(List<ArticleView> targets) async {
    setState(() {
      _running = true;
      _cancel = false;
      _done = 0;
      _updated = 0;
      _unchanged = 0;
      _failed = 0;
      _summary = null;
    });

    final repo = ref.read(articleRepositoryProvider);
    for (final view in targets) {
      if (_cancel) break;
      final article = view.article;
      try {
        final patch = await repo.fetchPiecesPerPallet(
          supplier: view.supplier,
          sku: article.sku,
        );
        if (patch != null) {
          await repo.applyPiecesPerPallet(
            article.id,
            piecesPerPallet: patch.piecesPerPallet,
            unit: patch.unitHint,
          );
          _updated++;
        } else {
          _unchanged++;
        }
      } catch (_) {
        _failed++;
      }
      _done++;
      if (mounted) setState(() {});
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }

    ref.invalidate(articlesProvider);
    if (!mounted) return;
    setState(() {
      _running = false;
      _summary = StringsSv.refreshPiecesPerPalletSummary(
        _updated,
        _unchanged,
        _failed,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final articlesAsync = ref.watch(articlesProvider);

    return Scaffold(
      appBar: BauhausAppBar(title: const Text(StringsSv.refreshPiecesPerPalletTitle)),
      body: articlesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => BauhausErrorState(error: e),
        data: (articles) {
          final targets = _missing(articles);
          if (targets.isEmpty && !_running && _summary == null) {
            return const BauhausEmptyState(
              icon: Icons.inventory,
              title: StringsSv.refreshPiecesPerPalletNone,
            );
          }

          return Padding(
            padding: const EdgeInsets.all(BauhausSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  StringsSv.refreshPiecesPerPalletIntro,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: BauhausSpacing.md),
                Text(
                  '${targets.length} artiklar saknar styck per pall',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                if (_running) ...[
                  const SizedBox(height: BauhausSpacing.lg),
                  LinearProgressIndicator(
                    value: targets.isEmpty
                        ? null
                        : _done / targets.length,
                  ),
                  const SizedBox(height: BauhausSpacing.sm),
                  Text(
                    StringsSv.refreshPiecesPerPalletProgress(
                      _done,
                      targets.length,
                    ),
                  ),
                ],
                if (_summary != null) ...[
                  const SizedBox(height: BauhausSpacing.lg),
                  Text(_summary!),
                ],
                const Spacer(),
                if (_running)
                  OutlinedButton(
                    onPressed: () => setState(() => _cancel = true),
                    child: const Text(StringsSv.refreshPiecesPerPalletCancel),
                  )
                else
                  FilledButton(
                    onPressed: targets.isEmpty
                        ? null
                        : () => _runAll(targets),
                    child: const Text(StringsSv.refreshPiecesPerPalletAll),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
