import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/article_repository.dart';
import '../../domain/article_search.dart';
import '../../domain/count_priority.dart';
import '../../domain/inventory_math.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_theme.dart';

/// Översikten "Borde inventeras snart": artiklarna sorterade efter när lagret
/// tar slut, så att räkningen börjar där siffrorna behövs först.
///
/// Siffran till vänster är antalet dagar lagret räknas räcka: röd när det är
/// två dagar eller mindre, gul upp till en vecka, annars lugn grå.
class CountPriorityList extends ConsumerWidget {
  const CountPriorityList({
    super.key,
    required this.onPick,
    this.maxRows = 25,
  });

  /// Anropas med artikel-id när man trycker på en rad.
  final void Function(String articleId) onPick;

  /// Hur många rader som visas innan resten får vänta till nästa inventering.
  final int maxRows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loading = ref.watch(restockForecastsProvider).isLoading;
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final ranked = ref.watch(countPriorityProvider);
    if (ranked.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          BauhausSpacing.md,
          BauhausSpacing.md,
          BauhausSpacing.md,
          BauhausSpacing.lg,
        ),
        child: Text(
          StringsSv.countPriorityEmpty,
          style: const TextStyle(color: BauhausColors.muted, fontSize: 13),
        ),
      );
    }

    final visible = ranked.take(maxRows).toList(growable: false);
    final divider = Theme.of(context).dividerColor;

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: BauhausSpacing.xl),
      itemCount: visible.length + 1,
      separatorBuilder: (context, index) =>
          index == 0 ? const SizedBox.shrink() : Divider(height: 1, color: divider),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              BauhausSpacing.md,
              0,
              BauhausSpacing.md,
              BauhausSpacing.xs,
            ),
            child: Text(
              StringsSv.countPriorityHint,
              style: const TextStyle(color: BauhausColors.muted, fontSize: 12),
            ),
          );
        }
        return _PriorityRow(
          entry: visible[index - 1],
          onTap: onPick,
        );
      },
    );
  }
}

class _PriorityRow extends StatelessWidget {
  const _PriorityRow({required this.entry, required this.onTap});

  final CountPriority<ArticleView> entry;
  final void Function(String articleId) onTap;

  @override
  Widget build(BuildContext context) {
    final view = entry.item;
    final article = view.article;
    final location = articleLocation(article.notes);
    final lastCount = view.lastCountedQuantity;
    final parts = <String>[
      if (lastCount != null)
        StringsSv.stockLeftLabel(formatQuantity(lastCount, view.unit))
      else
        StringsSv.notCountedYet,
    ];
    if (location != null) parts.insert(0, location);
    final subtitle = parts.join(' · ');

    return InkWell(
      onTap: () => onTap(article.id),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          BauhausSpacing.md,
          BauhausSpacing.sm,
          BauhausSpacing.sm,
          BauhausSpacing.sm,
        ),
        child: Row(
          children: [
            _DaysBadge(days: entry.daysLeft),
            const SizedBox(width: BauhausSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: BauhausColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: BauhausColors.muted),
          ],
        ),
      ),
    );
  }
}

/// Antal dagar lagret räcker, i färg – samma språk som resten av appen.
class _DaysBadge extends StatelessWidget {
  const _DaysBadge({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    final late = days <= 2;
    final soon = days <= 7;
    final background = late
        ? BauhausColors.red
        : soon
            ? BauhausColors.yellow
            : BauhausColors.canvas;
    final foreground = late ? Colors.white : BauhausColors.ink;

    return Container(
      width: 52,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: late || soon ? background : BauhausColors.divider,
        ),
      ),
      child: Text(
        StringsSv.daysLeftShort(days),
        maxLines: 1,
        style: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w700,
          fontSize: 13,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
