import 'package:flutter/material.dart';

import '../../data/article_repository.dart';
import '../../domain/article_search.dart';
import '../../domain/inventory_math.dart';
import '../../domain/inventory_status.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/stock_status_ui.dart';

/// Artikellistan som kort: en artikel per rad utan sidledsscroll.
///
/// Visar det som behövs för att välja artikel med en hand: namn, artikelnr,
/// senaste räkning, mål och avvikelse i färg.
class ArticleCards extends StatelessWidget {
  const ArticleCards({
    super.key,
    required this.articles,
    required this.onTap,
    this.onQuickCount,
    this.onEditLocation,
    this.onEditTarget,
  });

  final List<ArticleView> articles;
  final void Function(ArticleView view) onTap;

  /// Sätts när en inventering pågår: då går det att räkna direkt i listan.
  final void Function(ArticleView view)? onQuickCount;

  /// Sätts när hyllplatsen får ändras genom att trycka på den i kortet.
  final void Function(ArticleView view)? onEditLocation;

  /// Sätts när målet får ändras genom att trycka på det i kortet.
  final void Function(ArticleView view)? onEditTarget;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: BauhausSpacing.xl),
      itemCount: articles.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final view = articles[index];
        final article = view.article;
        final counted = view.lastCountedQuantity;
        final location = articleLocation(article.notes);
        final delta = inventoryDelta(
          targetQuantity: article.targetQuantity,
          countedQuantity: counted,
        );
        final status = counted == null
            ? StockStatus.unknown
            : StockStatus.fromDelta(delta);
        // Målet flyttar ner till raden med hyllplatsen när det går att ändra
        // där, så det inte står två gånger.
        final targetLabel =
            '${StringsSv.target} ${formatQuantity(article.targetQuantity, view.unit)}';
        final subtitle = [
          article.sku,
          if (counted != null)
            '${StringsSv.latest} ${formatQuantity(counted, view.unit)}'
          else
            StringsSv.notCounted,
          if (onEditTarget == null) targetLabel,
        ].join(' · ');

        return InkWell(
          onTap: () => onTap(view),
          onLongPress: onQuickCount == null
              ? null
              : () => onQuickCount!(view),
          child: Container(
            constraints: const BoxConstraints(minHeight: 72),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: stockStatusColor(status), width: 4),
              ),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: BauhausSpacing.md,
              vertical: BauhausSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Två rader är reserverade även för korta namn, så
                      // korten har samma höjd och listan inte hoppar när man
                      // scrollar. Kortet blir aldrig högre av ett långt namn.
                      SizedBox(
                        height: 40,
                        width: double.infinity,
                        child: Text(
                          article.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: BauhausColors.muted,
                        ),
                      ),
                      // Hyllplats och mål på samma rad. Tryck på respektive
                      // del för att ändra den direkt i listan.
                      if (location != null || onEditTarget != null) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            if (location != null)
                              Expanded(
                                flex: 3,
                                child: _MetaAction(
                                  onTap: onEditLocation == null
                                      ? null
                                      : () => onEditLocation!(view),
                                  icon: Icons.place_outlined,
                                  label: location,
                                  showEdit: onEditLocation != null,
                                ),
                              ),
                            if (location != null && onEditTarget != null)
                              const SizedBox(width: BauhausSpacing.sm),
                            if (onEditTarget != null)
                              Expanded(
                                flex: 2,
                                child: _MetaAction(
                                  onTap: () => onEditTarget!(view),
                                  icon: Icons.flag_outlined,
                                  label: targetLabel,
                                  showEdit: true,
                                  alignRight: location != null,
                                  tooltip: StringsSv.editTarget,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (article.manualOrder)
                  const Padding(
                    padding: EdgeInsets.only(left: BauhausSpacing.sm),
                    child: Icon(
                      Icons.shopping_cart_outlined,
                      size: 18,
                      color: BauhausColors.statusUnder,
                    ),
                  ),
                if (counted != null)
                  Padding(
                    padding: const EdgeInsets.only(left: BauhausSpacing.sm),
                    child: Text(
                      deviationLabel(
                        counted: true,
                        delta: delta,
                        unit: view.unit,
                        status: status,
                      ),
                      // En rad alltid: avvikelsen får aldrig ändra kortets
                      // höjd, bara bredden.
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.fade,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: stockStatusColor(status),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                if (onQuickCount == null)
                  const Icon(
                    Icons.chevron_right,
                    color: BauhausColors.borderSubtle,
                  )
                else
                  IconButton(
                    tooltip: StringsSv.quickCountTitle,
                    onPressed: () => onQuickCount!(view),
                    icon: const Icon(Icons.playlist_add_check_outlined),
                    style: IconButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Liten tryckbar rad i kortet (hyllplats eller mål). Håller 40 dp höjd så
/// träffytan funkar med tummen utan att kortet blir högre.
class _MetaAction extends StatelessWidget {
  const _MetaAction({
    this.onTap,
    required this.icon,
    required this.label,
    this.showEdit = false,
    this.alignRight = false,
    this.tooltip,
  });

  final VoidCallback? onTap;
  final IconData icon;
  final String label;
  final bool showEdit;
  final bool alignRight;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    Widget content = Row(
      mainAxisAlignment:
          alignRight ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: BauhausColors.muted),
        const SizedBox(width: 2),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: BauhausColors.muted),
          ),
        ),
        if (showEdit) ...[
          const SizedBox(width: 2),
          const Icon(
            Icons.edit_outlined,
            size: 14,
            color: BauhausColors.borderSubtle,
          ),
        ],
      ],
    );
    final message = tooltip;
    if (message != null) {
      content = Tooltip(message: message, child: content);
    }
    return InkWell(
      onTap: onTap,
      borderRadius: BauhausRadius.sm,
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
        child: content,
      ),
    );
  }
}
