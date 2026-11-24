import 'package:flutter/material.dart';

import '../../data/article_repository.dart';
import '../../data/database/database.dart';
import '../../domain/article_search.dart';
import '../../domain/inventory_math.dart';
import '../../domain/inventory_status.dart';
import '../../domain/shelf_groups.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/stock_status_ui.dart';
import 'quantity_field.dart';

/// Inventeringen som kort: en artikel per rad, allt synligt utan sidledsscroll.
///
/// Raden rymmer namn, mål, förra räkningen och antalsfältet med 48 dp-knappar,
/// så att hela räkningen kan göras med en hand och handskar på.
///
/// Artiklarna delas in i hyllblock med en rubrik per hylla ("HYLLA 4 · 2 av 5
/// räknade"), så att man kan beta av lagret hylla för hylla i stället för att
/// scrolla genom allt.
class CountCards extends StatefulWidget {
  const CountCards({
    super.key,
    required this.articles,
    required this.counts,
    required this.focusNodes,
    required this.onChanged,
    required this.onSubmitted,
    required this.onTap,
    this.scrollToRow,
  });

  final List<ArticleView> articles;
  final Map<String, double> counts;
  final Map<String, FocusNode> focusNodes;
  final void Function(Article article, double? value) onChanged;
  final void Function(int index) onSubmitted;
  final void Function(int index) onTap;

  /// "Nästa oräknade" behöver kunna hoppa till en rad som inte är byggd än.
  final ValueNotifier<int?>? scrollToRow;

  @override
  State<CountCards> createState() => _CountCardsState();
}

class _CountCardsState extends State<CountCards> {
  final _controller = ScrollController();

  /// Raderas om varje build så att scrollhopp räknar med rätt radhöjder.
  List<ShelfRow> _rows = const [];
  double _rowExtent = 116;
  double _headerExtent = 44;

  @override
  void initState() {
    super.initState();
    widget.scrollToRow?.addListener(_handleScrollToRow);
  }

  @override
  void didUpdateWidget(CountCards oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollToRow != widget.scrollToRow) {
      oldWidget.scrollToRow?.removeListener(_handleScrollToRow);
      widget.scrollToRow?.addListener(_handleScrollToRow);
    }
  }

  @override
  void dispose() {
    widget.scrollToRow?.removeListener(_handleScrollToRow);
    _controller.dispose();
    super.dispose();
  }

  /// Avståndet till en artikelrad, med hänsyn till hyllrubrikerna ovanför.
  double _offsetForArticle(int articleIndex) {
    var offset = 0.0;
    for (final row in _rows) {
      if (row.articleIndex == articleIndex) return offset;
      offset += row.isHeader ? _headerExtent : _rowExtent;
    }
    return offset;
  }

  void _handleScrollToRow() {
    final row = widget.scrollToRow?.value;
    if (row == null || row < 0 || !_controller.hasClients) return;
    final target = _offsetForArticle(row).clamp(
      _controller.position.minScrollExtent,
      _controller.position.maxScrollExtent,
    );
    _controller.animateTo(
      target,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Raden måste växa med systemets textstorlek, annars klipps namnet.
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final clamp = scale.clamp(1.0, 1.45);
    final extent = 116 * clamp;
    final headerExtent = 44 * clamp;
    _rowExtent = extent;
    _headerExtent = headerExtent;
    final divider = Theme.of(context).dividerColor;

    final rows = shelfRowsFor(
      articleCount: widget.articles.length,
      locationOf: (index) =>
          articleLocation(widget.articles[index].article.notes),
      isCounted: (index) =>
          widget.counts.containsKey(widget.articles[index].article.id),
      unplacedLabel: StringsSv.shelfNoLocation,
    );
    _rows = rows;
    // Står allt på samma hylla upprepas hyllan redan på raden – då behövs
    // ingen extra plats för rubriken i sidled heller.
    final grouped = rows.any((row) => row.isHeader);

    return ListView.builder(
      controller: _controller,
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: rows.length,
      itemExtentBuilder: (index, _) =>
          rows[index].isHeader ? headerExtent : extent,
      itemBuilder: (context, index) {
        final row = rows[index];
        if (row.isHeader) {
          return _ShelfHeaderRow(
            label: row.shelf ?? '',
            counted: row.counted,
            total: row.total,
          );
        }

        final articleIndex = row.articleIndex!;
        final view = widget.articles[articleIndex];
        final article = view.article;
        final current = widget.counts[article.id];
        final delta = current == null
            ? null
            : inventoryDelta(
                targetQuantity: article.targetQuantity,
                countedQuantity: current,
              );
        final status = StockStatus.fromDelta(delta);
        final lastCount = view.lastCountedQuantity;
        final location = articleLocation(article.notes);
        final subtitle = [
          '${StringsSv.target} '
              '${formatQuantity(article.targetQuantity, view.unit)}',
          if (lastCount != null)
            '${StringsSv.latest} ${formatQuantity(lastCount, view.unit)}',
          article.sku,
        ].join(' · ');

        return InkWell(
          onTap: () => widget.onTap(articleIndex),
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: stockStatusColor(status), width: 4),
                bottom: BorderSide(color: divider),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(
              BauhausSpacing.md,
              BauhausSpacing.sm,
              BauhausSpacing.sm,
              BauhausSpacing.sm,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        article.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (current != null)
                      Padding(
                        padding:
                            const EdgeInsets.only(left: BauhausSpacing.sm),
                        child: Text(
                          deviationLabel(
                            counted: true,
                            delta: delta,
                            unit: view.unit,
                            status: status,
                          ),
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.fade,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: stockStatusColor(status),
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ),
                    // Hyllplatsen syns tills raden är räknad, då avvikelsen
                    // tar platsen i stället. I hyllblock står hyllan i
                    // rubriken och upprepas inte på varje rad.
                    if (!grouped && current == null && location != null)
                      Flexible(
                        child: Padding(
                          padding:
                              const EdgeInsets.only(left: BauhausSpacing.sm),
                          child: Text(
                            location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 12,
                              color: BauhausColors.muted,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: BauhausColors.muted,
                  ),
                ),
                const SizedBox(height: BauhausSpacing.xs),
                QuantityField(
                  key: ValueKey(article.id),
                  focusNode: widget.focusNodes[article.id],
                  unit: view.unit,
                  initial: current,
                  lastCount: lastCount,
                  onChanged: (value) => widget.onChanged(article, value),
                  onSubmitted: () => widget.onSubmitted(articleIndex),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Rubrikraden som delar listan i hyllor.
class _ShelfHeaderRow extends StatelessWidget {
  const _ShelfHeaderRow({
    required this.label,
    required this.counted,
    required this.total,
  });

  final String label;
  final int counted;
  final int total;

  @override
  Widget build(BuildContext context) {
    final done = total > 0 && counted >= total;
    return Container(
      color: BauhausColors.canvas,
      padding: const EdgeInsets.symmetric(horizontal: BauhausSpacing.md),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_box_outlined : Icons.list_alt,
            size: 16,
            color: done ? BauhausColors.statusOk : BauhausColors.muted,
          ),
          const SizedBox(width: BauhausSpacing.sm),
          Expanded(
            child: Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                letterSpacing: 0.6,
              ),
            ),
          ),
          Text(
            StringsSv.shelfCounted(counted, total),
            style: const TextStyle(
              fontSize: 12,
              color: BauhausColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
