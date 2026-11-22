import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/trash/line_trash_store.dart';
import '../../data/trash/trash_store.dart';
import '../../data/user_message.dart';
import '../../domain/date_labels.dart';
import '../../domain/inventory_math.dart';
import '../../domain/inventory_unit.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';

/// Papperskorg: borttagna artiklar och räkningar som går att återställa.
class TrashScreen extends ConsumerStatefulWidget {
  const TrashScreen({super.key});

  @override
  ConsumerState<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends ConsumerState<TrashScreen> {
  bool _busy = false;

  Future<void> _restoreArticle(TrashEntry entry) async {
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
      _tell(StringsSv.trashRestored(entry.article.name));
    } catch (e) {
      if (!mounted) return;
      _tell(userMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreLine(TrashedLine line) async {
    setState(() => _busy = true);
    try {
      // upsertLine tar själv bort papperskorgsposten och sätter updatedAt = nu.
      await ref.read(inventoryRepositoryProvider).upsertLine(
            sessionId: line.sessionId,
            articleId: line.articleId,
            countedQuantity: line.quantity,
          );
      ref.invalidate(lineTrashProvider);
      if (!mounted) return;
      _tell(StringsSv.trashLineRestored(line.articleName));
    } catch (e) {
      if (!mounted) return;
      _tell(userMessage(e));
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
      await ref.read(lineTrashStoreProvider).clear();
      ref.invalidate(trashProvider);
      ref.invalidate(lineTrashProvider);
      if (!mounted) return;
      _tell(StringsSv.trashCleared);
    } catch (e) {
      if (!mounted) return;
      _tell(userMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _tell(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final articlesAsync = ref.watch(trashProvider);
    final linesAsync = ref.watch(lineTrashProvider);
    final articles = articlesAsync.asData?.value ?? const <TrashEntry>[];
    final lines = linesAsync.asData?.value ?? const <TrashedLine>[];
    final activeSessionId =
        ref.watch(activeSessionProvider).asData?.value?.id;

    return Scaffold(
      appBar: BauhausAppBar(
        title: const Text(StringsSv.trashTitle),
        actions: [
          IconButton(
            tooltip: StringsSv.trashClear,
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: _busy || (articles.isEmpty && lines.isEmpty)
                ? null
                : _clearAll,
          ),
        ],
      ),
      body: (articlesAsync.isLoading || linesAsync.isLoading)
          ? const Center(child: CircularProgressIndicator())
          : (articlesAsync.hasError
              ? BauhausErrorState(error: articlesAsync.error!)
              : (linesAsync.hasError
                  ? BauhausErrorState(error: linesAsync.error!)
                  : _list(context, articles, lines, activeSessionId))),
    );
  }

  Widget _list(
    BuildContext context,
    List<TrashEntry> articles,
    List<TrashedLine> lines,
    String? activeSessionId,
  ) {
    if (articles.isEmpty && lines.isEmpty) {
      return const BauhausEmptyState(
        icon: Icons.delete_outline,
        title: StringsSv.trashEmpty,
        message: StringsSv.trashEmptyBody,
      );
    }
    final muted = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: BauhausColors.muted,
        );

    return ListView(
      padding: const EdgeInsets.all(BauhausSpacing.md),
      children: [
        if (articles.isNotEmpty) ...[
          _sectionHeader(
            StringsSv.trashArticlesTitle,
            StringsSv.trashCount(articles.length),
          ),
          for (final entry in articles)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                entry.article.name,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${entry.article.sku} · '
                '${StringsSv.trashDeletedAt(formatShortStamp(entry.deletedAt))}',
                style: muted,
              ),
              trailing: TextButton.icon(
                onPressed: _busy ? null : () => _restoreArticle(entry),
                icon: const Icon(Icons.restore, size: 18),
                label: const Text(StringsSv.trashRestore),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
              ),
            ),
        ],
        if (lines.isNotEmpty) ...[
          _sectionHeader(
            StringsSv.trashLinesTitle,
            StringsSv.trashLineCount(lines.length),
          ),
          for (final line in lines)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(line.articleName, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                '${formatQuantity(
                  line.quantity,
                  InventoryUnit.tryParse(line.unit) ?? InventoryUnit.piece,
                )} · '
                '${StringsSv.trashDeletedAt(formatShortStamp(line.deletedAt))}',
                style: muted,
              ),
              trailing: line.sessionId == activeSessionId
                  ? TextButton.icon(
                      onPressed: _busy ? null : () => _restoreLine(line),
                      icon: const Icon(Icons.restore, size: 18),
                      label: const Text(StringsSv.trashRestore),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                    )
                  : Text(
                      StringsSv.trashLineClosed,
                      style: muted,
                    ),
            ),
        ],
      ],
    );
  }

  Widget _sectionHeader(String title, String count) {
    return Padding(
      padding: const EdgeInsets.only(
        top: BauhausSpacing.sm,
        bottom: BauhausSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          BauhausStatChip(label: count),
        ],
      ),
    );
  }
}
