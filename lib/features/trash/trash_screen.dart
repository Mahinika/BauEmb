import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/trash/trash_store.dart';
import '../../data/user_message.dart';
import '../../domain/date_labels.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';

/// Papperskorg: borttagna artiklar som går att återställa.
class TrashScreen extends ConsumerStatefulWidget {
  const TrashScreen({super.key});

  @override
  ConsumerState<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends ConsumerState<TrashScreen> {
  bool _busy = false;

  Future<void> _restore(TrashEntry entry) async {
    setState(() => _busy = true);
    try {
      // upsert sätter updatedAt till nu, vilket gör att återställningen vinner
      // över serverns tombstone vid nästa synk.
      await ref
          .read(articleRepositoryProvider)
          .upsert(entry.article.toCompanion(false));
      await ref.read(trashStoreProvider).remove(entry.article.id);
      ref.invalidate(trashProvider);
      ref.invalidate(articlesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(StringsSv.trashRestored(entry.article.name))),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(userMessage(e))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearAll() async {
    final confirm = await showBauhausConfirmDialog(
      context: context,
      title: StringsSv.trashClearTitle,
      message: StringsSv.trashClearBody,
      confirmLabel: StringsSv.trashClear,
      destructive: true,
    );
    if (confirm != true) return;

    setState(() => _busy = true);
    try {
      await ref.read(trashStoreProvider).clear();
      ref.invalidate(trashProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(StringsSv.trashCleared)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(userMessage(e))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(trashProvider);
    final entries = entriesAsync.asData?.value ?? const <TrashEntry>[];
    final muted = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: BauhausColors.muted,
        );

    return Scaffold(
      appBar: BauhausAppBar(
        title: const Text(StringsSv.trashTitle),
        actions: [
          IconButton(
            tooltip: StringsSv.trashClear,
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: _busy || entries.isEmpty ? null : _clearAll,
          ),
        ],
      ),
      body: entriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => BauhausErrorState(error: e),
        data: (entries) {
          if (entries.isEmpty) {
            return const BauhausEmptyState(
              icon: Icons.delete_outline,
              title: StringsSv.trashEmpty,
              message: StringsSv.trashEmptyBody,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(BauhausSpacing.md),
            itemCount: entries.length + 1,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: BauhausSpacing.sm),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: BauhausStatChip(
                      label: StringsSv.trashCount(entries.length),
                    ),
                  ),
                );
              }
              final entry = entries[index - 1];
              final article = entry.article;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(article.name, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  '${article.sku} · '
                  '${StringsSv.trashDeletedAt(formatShortStamp(entry.deletedAt))}',
                  style: muted,
                ),
                trailing: TextButton.icon(
                  onPressed: _busy ? null : () => _restore(entry),
                  icon: const Icon(Icons.restore, size: 18),
                  label: const Text(StringsSv.trashRestore),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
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
