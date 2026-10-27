import 'package:flutter/material.dart';

import '../domain/inventory_math.dart';
import '../domain/inventory_status.dart';
import '../domain/inventory_unit.dart';
import 'bauhaus_theme.dart';

Color stockStatusColor(StockStatus status) => switch (status) {
      StockStatus.ok => BauhausColors.statusOk,
      StockStatus.under => BauhausColors.statusUnder,
      StockStatus.over => BauhausColors.statusOver,
      StockStatus.unknown => BauhausColors.statusUnknown,
    };

String deviationLabel({
  required bool counted,
  required double? delta,
  required InventoryUnit unit,
  required StockStatus status,
}) {
  if (!counted || delta == null) return '–';
  final mark = switch (status) {
    StockStatus.ok => '=',
    StockStatus.under => '↓',
    StockStatus.over => '↑',
    StockStatus.unknown => '–',
  };
  return '$mark ${formatDelta(delta, unit)}';
}
