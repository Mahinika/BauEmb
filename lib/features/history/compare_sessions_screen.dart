import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/article_repository.dart';
import '../../data/database/database.dart';
import '../../domain/date_labels.dart';
import '../../domain/inventory_math.dart';
import '../../domain/inventory_unit.dart';
import '../../domain/session_diff.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';
import '../article/article_detail_screen.dart';

/// Jämför två avslutade inventeringar och visar bara det som ändrades.
class CompareSessionsScreen extends ConsumerStatefulWidget {
  const CompareSessionsScreen({super.key});

  @override
  ConsumerState<CompareSessionsScreen> createState() =>
      _CompareSessionsScreenState();
}

class _CompareSessionsScreenState extends ConsumerState<CompareSessionsScreen> {
  String? _beforeId;
  String? _afterId;

  @override
  Widget build(BuildContext context) {
    final sessionsAsync = ref.watch(completedSessionsProvider);

    return Scaffold(
      appBar: const BauhausAppBar(title: Text(StringsSv.compareTitle)),
      body: sessionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => BauhausErrorState(error: e),
        data: (sessions) {
          if (sessions.length < 2) {
            return const BauhausEmptyState(
              icon: Icons.compare_arrows,
              title: StringsSv.compareNeedsTwo,
            );
          }
          // Nyast först i listan: senaste inventeringen är "Efter" och den
          // näst senaste "Före", vilket är det man oftast vill se.
          final afterId = _afterId ?? sessions.first.id;
          final beforeId = _beforeId ?? sessions[1].id;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(BauhausSpacing.md),
                child: Column(
                  children: [
                    _SessionPicker(
                      label: StringsSv.compareBefore,
                      value: beforeId,
                      sessions: sessions,
                      onChanged: (id) => setState(() => _beforeId = id),
                    ),
                    const SizedBox(height: BauhausSpacing.sm),
                    _SessionPicker(
                      label: StringsSv.compareAfter,
                      value: afterId,
                      sessions: sessions,
                      onChanged: (id) => setState(() => _afterId = id),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: beforeId == afterId
                    ? const BauhausEmptyState(
                        icon: Icons.compare_arrows,
                        title: StringsSv.compareSameSelection,
                      )
                    : _DiffList(beforeId: beforeId, afterId: afterId),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SessionPicker extends StatelessWidget {
  const _SessionPicker({
    required this.label,
    required this.value,
    required this.sessions,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<InventorySession> sessions;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          items: [
            for (final session in sessions)
              DropdownMenuItem<String>(
                value: session.id,
                child: Text(
                  session.completedAt == null
                      ? session.id
                      : formatDateTime(session.completedAt!),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _DiffList extends ConsumerWidget {
  const _DiffList({required this.beforeId, required this.afterId});

  final String beforeId;
  final String afterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final beforeAsync = ref.watch(sessionCountsProvider(beforeId));
    final afterAsync = ref.watch(sessionCountsProvider(afterId));
    final articles =
        ref.watch(articlesProvider).asData?.value ?? const <ArticleView>[];

    if (beforeAsync.isLoading || afterAsync.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (beforeAsync.hasError) {
      return BauhausErrorState(error: beforeAsync.error!);
    }
    if (afterAsync.hasError) {
      return BauhausErrorState(error: afterAsync.error!);
    }

    final diffs = compareSessionCounts(
      before: beforeAsync.requireValue,
      after: afterAsync.requireValue,
    );
    if (diffs.isEmpty) {
      return const BauhausEmptyState(
        icon: Icons.check_circle_outline,
        title: StringsSv.compareEmpty,
      );
    }

    final views = {for (final view in articles) view.article.id: view};
    final muted = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: BauhausColors.muted,
        );

    return ListView.separated(
      padding: const EdgeInsets.all(BauhausSpacing.md),
      itemCount: diffs.length + 1,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: BauhausSpacing.sm),
            child: Align(
              alignment: Alignment.centerLeft,
              child: BauhausStatChip(
                label: StringsSv.compareChanged(diffs.length),
              ),
            ),
          );
        }
        final diff = diffs[index - 1];
        final view = views[diff.articleId];
        final unit = view?.unit ?? InventoryUnit.piece;
        final name = view?.article.name ?? diff.articleId;
        final beforeLabel = diff.before == null
            ? StringsSv.notCounted
            : formatQuantity(diff.before!, unit);
        final afterLabel = diff.after == null
            ? StringsSv.notCounted
            : formatQuantity(diff.after!, unit);

        return ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(name, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            StringsSv.compareRow(beforeLabel, afterLabel),
            style: muted,
          ),
          trailing: Text(
            _deltaLabel(diff, unit),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: (diff.delta ?? 0) < 0
                  ? Theme.of(context).colorScheme.error
                  : BauhausColors.ink,
            ),
          ),
          onTap: view == null
              ? null
              : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ArticleDetailScreen(articleId: diff.articleId),
                    ),
                  ),
        );
      },
    );
  }

  String _deltaLabel(SessionDiff diff, InventoryUnit unit) {
    if (diff.isNew) return StringsSv.compareNew;
    if (diff.isRemoved) return StringsSv.compareRemoved;
    final delta = diff.delta ?? 0;
    final sign = delta > 0 ? '+' : '−';
    return '$sign${formatQuantity(delta.abs(), unit)}';
  }
}
