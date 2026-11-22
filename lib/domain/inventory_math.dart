import 'inventory_unit.dart';

/// Avvikelse i artikelns inventeringsenhet.
double inventoryDelta({
  required double targetQuantity,
  required double? countedQuantity,
}) {
  if (countedQuantity == null) return 0;
  return countedQuantity - targetQuantity;
}

/// Omräkning till styck (null om [piecesPerPallet] saknas).
double? quantityToPieces({
  required double quantity,
  required InventoryUnit unit,
  required int? piecesPerPallet,
}) {
  if (piecesPerPallet == null || piecesPerPallet <= 0) return null;
  return switch (unit) {
    InventoryUnit.piece => quantity,
    InventoryUnit.pallet => quantity * piecesPerPallet,
  };
}

String? secondaryPiecesLabel({
  required double quantity,
  required InventoryUnit unit,
  required int? piecesPerPallet,
}) {
  final pieces = quantityToPieces(
    quantity: quantity,
    unit: unit,
    piecesPerPallet: piecesPerPallet,
  );
  if (pieces == null) return null;
  if (unit == InventoryUnit.piece && piecesPerPallet != null) {
    final pallets = quantity / piecesPerPallet;
    return '≈ ${_formatNum(pallets)} pall';
  }
  return '${_formatNum(pieces)} st';
}

String formatOrderQuantityLabel({
  required double quantity,
  required InventoryUnit unit,
  required int? piecesPerPallet,
}) {
  final base = formatQuantity(quantity, unit);
  if (unit == InventoryUnit.piece &&
      piecesPerPallet != null &&
      piecesPerPallet > 0 &&
      quantity >= piecesPerPallet * 0.5) {
    final pallets = quantity / piecesPerPallet;
    final pallStr = _formatNum(pallets).replaceAll('.', ',');
    return '$base · ca $pallStr pall';
  }
  return base;
}

/// Tolkar ett inmatat antal. Komma och punkt fungerar som decimaltecken och
/// mellanslag (även hårt) räknas bort som tusentalsavgränsare, så att
/// "1 200,5" blir 1200.5. Null när texten inte är ett tal.
double? parseQuantityInput(String? text) {
  if (text == null) return null;
  final cleaned = text
      .replaceAll(RegExp(r'[\s\u00A0\u202F]'), '')
      .replaceAll(',', '.');
  if (cleaned.isEmpty) return null;
  final value = double.tryParse(cleaned);
  if (value == null || value.isNaN || value.isInfinite) return null;
  return value;
}

String formatQuantity(double value, InventoryUnit unit) {
  return '${_formatNum(value)} ${unit.labelSvPlural}';
}

String formatDelta(double delta, InventoryUnit unit) {
  final sign = delta > 0 ? '+' : '';
  return '$sign${_formatNum(delta)} ${unit.labelSvPlural}';
}

String _formatNum(double n) {
  if (n == n.roundToDouble()) return n.round().toString();
  return n.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');
}
