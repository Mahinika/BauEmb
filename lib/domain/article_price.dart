import 'inventory_math.dart';
import 'inventory_unit.dart';

/// Formaterar belopp i SEK (exkl. moms), t.ex. `3 765 kr` eller `40,59 kr`.
String formatSekExVat(double amount) {
  final negative = amount < 0;
  final abs = amount.abs();
  final whole = abs.truncate();
  final frac = ((abs - whole) * 100).round();
  final hasFrac = frac != 0;
  final wholeStr = _groupThousands(whole);
  final body = hasFrac
      ? '$wholeStr,${frac.toString().padLeft(2, '0')}'
      : wholeStr;
  return '${negative ? '−' : ''}$body kr';
}

String _groupThousands(int n) {
  final s = n.toString();
  if (s.length <= 3) return s;
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
    buf.write(s[i]);
  }
  return buf.toString();
}

String formatPriceExVatLabel({
  required double? unitPriceExVat,
  String? priceUnitLabel,
}) {
  if (unitPriceExVat == null) return '–';
  final base = formatSekExVat(unitPriceExVat);
  final unit = priceUnitLabel?.trim();
  if (unit == null || unit.isEmpty) {
    return '$base exkl. moms';
  }
  final suffix = unit.startsWith('/') ? unit : unit;
  return '$base exkl. moms $suffix';
}

/// Kort form för tabellkolumn (utan "exkl. moms").
String formatPriceColumn({
  required double? unitPriceExVat,
  String? priceUnitLabel,
}) {
  if (unitPriceExVat == null) return '–';
  final base = formatSekExVat(unitPriceExVat);
  final unit = priceUnitLabel?.trim();
  if (unit == null || unit.isEmpty) return base;
  return '$base $unit';
}

/// Om priset är per kg (eller liknande viktvolym) går det inte att summera order.
bool isNonSummablePriceUnit(String? priceUnitLabel) {
  if (priceUnitLabel == null) return false;
  final lower = priceUnitLabel.toLowerCase();
  return lower.contains('/ kg') || lower.contains('/kg');
}

/// Radsumma exkl. moms när enheten är entydig; annars null.
double? orderLineTotalExVat({
  required double? unitPriceExVat,
  required String? priceUnitLabel,
  required double quantityToOrder,
  required InventoryUnit orderUnit,
  required int? piecesPerPallet,
}) {
  if (unitPriceExVat == null || unitPriceExVat < 0) return null;
  if (isNonSummablePriceUnit(priceUnitLabel)) return null;

  final label = priceUnitLabel?.toLowerCase() ?? '';
  final pricePerPiece = label.contains('styck') || label.contains('st');

  if (orderUnit == InventoryUnit.piece && (pricePerPiece || label.isEmpty)) {
    return unitPriceExVat * quantityToOrder;
  }

  if (pricePerPiece) {
    final pieces = quantityToPieces(
      quantity: quantityToOrder,
      unit: orderUnit,
      piecesPerPallet: piecesPerPallet,
    );
    if (pieces == null) return null;
    return unitPriceExVat * pieces;
  }

  if (orderUnit == InventoryUnit.pallet) {
    if (label.contains('pall')) {
      return unitPriceExVat * quantityToOrder;
    }
    final ppp = piecesPerPallet;
    if (ppp != null && ppp > 0) {
      return unitPriceExVat * quantityToOrder * ppp;
    }
  }

  return null;
}

class OrderPriceSummary {
  const OrderPriceSummary({
    required this.totalExVat,
    required this.summedLineCount,
    required this.skippedLineCount,
  });

  final double totalExVat;
  final int summedLineCount;
  final int skippedLineCount;
}

class OrderLinePriceInput {
  const OrderLinePriceInput({
    required this.unitPriceExVat,
    required this.priceUnitLabel,
    required this.quantityToOrder,
    required this.orderUnit,
    required this.piecesPerPallet,
  });

  final double? unitPriceExVat;
  final String? priceUnitLabel;
  final double quantityToOrder;
  final InventoryUnit orderUnit;
  final int? piecesPerPallet;
}

OrderPriceSummary summarizeOrderLinePrices(List<OrderLinePriceInput> lines) {
  var total = 0.0;
  var summed = 0;
  var skipped = 0;
  for (final line in lines) {
    final lineTotal = orderLineTotalExVat(
      unitPriceExVat: line.unitPriceExVat,
      priceUnitLabel: line.priceUnitLabel,
      quantityToOrder: line.quantityToOrder,
      orderUnit: line.orderUnit,
      piecesPerPallet: line.piecesPerPallet,
    );
    if (lineTotal == null) {
      skipped++;
    } else {
      total += lineTotal;
      summed++;
    }
  }
  return OrderPriceSummary(
    totalExVat: total,
    summedLineCount: summed,
    skippedLineCount: skipped,
  );
}
