import 'package:flutter/material.dart';

import '../../data/article_repository.dart';
import '../../data/database/database.dart';
import '../../domain/article_search.dart';
import '../../domain/inventory_math.dart';
import '../../domain/inventory_status.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/stock_status_ui.dart';
import 'quantity_field.dart';

/// Inventeringen som kort: en artikel per rad, allt synligt utan sidledsscroll.
///
/// Raden rymmer namn, mål, förra räkningen och antalsfältet med 48 dp-knappar,
/// så att hela räkningen kan göras med en hand och handskar på.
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
  double _extent = 116;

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

  void _handleScrollToRow() {
    final row = widget.scrollToRow?.value;
    if (row == null || row < 0 || !_controller.hasClients) return;
    final target = (row * _extent).clamp(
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
    final extent = 116 * scale.clamp(1.0, 1.45);
    _extent = extent;
    final divider = Theme.of(context).dividerColor;

    return ListView.builder(
      controller: _controller,
      itemExtent: extent,
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: widget.articles.length,
      itemBuilder: (context, index) {
        final view = widget.articles[index];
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
          onTap: () => widget.onTap(index),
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
                    // tar platsen i stället.
                    if (current == null && location != null)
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
                  onSubmitted: () => widget.onSubmitted(index),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
