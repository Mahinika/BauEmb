import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/article_repository.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';

class ArticleReorderScreen extends ConsumerStatefulWidget {
  const ArticleReorderScreen({super.key});

  @override
  ConsumerState<ArticleReorderScreen> createState() =>
      _ArticleReorderScreenState();
}

class _ArticleReorderScreenState extends ConsumerState<ArticleReorderScreen> {
  List<ArticleView>? _items;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final articlesAsync = ref.watch(articlesProvider);
    return Scaffold(
      appBar: BauhausAppBar(title: const Text(StringsSv.reorderArticles)),
      body: articlesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => BauhausErrorState(error: e),
        data: (articles) {
          _items ??= [...articles];
          final items = _items!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(BauhausSpacing.md),
                child: Text(
                  StringsSv.reorderHint,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: BauhausColors.muted,
                      ),
                ),
              ),
              Expanded(
                child: ReorderableListView.builder(
                  itemCount: items.length,
                  // onReorderItem ger redan justerat nytt index.
                  onReorderItem: (oldIndex, newIndex) {
                    setState(() {
                      final moved = _items!.removeAt(oldIndex);
                      _items!.insert(newIndex, moved);
                    });
                  },
                  itemBuilder: (context, index) {
                    final view = items[index];
                    return ListTile(
                      key: ValueKey(view.article.id),
                      leading: const Icon(Icons.drag_handle),
                      title: Text(view.article.name),
                      subtitle: Text(view.article.sku),
                    );
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(BauhausSpacing.lg),
                  child: FilledButton(
                    onPressed: _saving
                        ? null
                        : () async {
                            setState(() => _saving = true);
                            try {
                              await ref
                                  .read(articleRepositoryProvider)
                                  .updateSortOrders(
                                    items.map((v) => v.article.id).toList(),
                                  );
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(StringsSv.reorderDone),
                                ),
                              );
                              Navigator.of(context).pop();
                            } finally {
                              if (mounted) setState(() => _saving = false);
                            }
                          },
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(StringsSv.save),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
