import 'package:flutter/material.dart';

import '../../data/inventory_repository.dart';
import '../../domain/inventory_math.dart';
import '../../domain/inventory_status.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/stock_status_ui.dart';

/// Artiklar med överskott, som kort i sammanfattningen.
class SurplusCards extends StatelessWidget {
  const SurplusCards({super.key, required this.lines});

  final List<InventoryLineView> lines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final line in lines) _row(context, line),
      ],
    );
  }

  Widget _row(BuildContext context, InventoryLineView line) {
    final article = line.article;
    final subtitle = [
      '${StringsSv.counted} '
          '${formatQuantity(line.countedQuantity, line.unit)}',
      '${StringsSv.target} ${formatQuantity(article.targetQuantity, line.unit)}',
    ].join(' · ');

    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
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
                    fontSize: 13,
                    color: BauhausColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: BauhausSpacing.sm),
          Text(
            formatDelta(line.delta, line.unit),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: stockStatusColor(StockStatus.over),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
