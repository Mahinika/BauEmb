import 'package:flutter/material.dart';

import '../../data/inventory_repository.dart';
import '../../domain/inventory_math.dart';
import '../../domain/inventory_status.dart';
import '../../strings_sv.dart';
import '../../theme/stock_status_ui.dart';
import '../sheet/sheet_table.dart';

class SurplusLinesSheet extends StatelessWidget {
  const SurplusLinesSheet({super.key, required this.lines});

  final List<InventoryLineView> lines;

  @override
  Widget build(BuildContext context) {
    return SheetTable(
      rowCount: lines.length,
      frozenLabel: StringsSv.name,
      frozenWidth: 168,
      columns: const [
        SheetColumn(label: StringsSv.sku, width: 112),
        SheetColumn(label: StringsSv.deviation, width: 120),
      ],
      frozenCell: (context, row) => SheetText(lines[row].article.name),
      cellBuilder: (context, row, column) {
        final line = lines[row];
        return switch (column) {
          0 => SheetText(line.article.sku),
          _ => SheetText(
              formatDelta(line.delta, line.unit),
              color: stockStatusColor(StockStatus.over),
              emphasis: true,
              tabular: true,
            ),
        };
      },
    );
  }
}
