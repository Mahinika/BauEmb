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

/// Enhetlig prisenhet i listor, t.ex. `/ st` eller `/ kg`.
String? canonicalPriceUnitSuffix(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  var t = raw.trim().toLowerCase();
  t = t.replaceAll(',', '.');
  if (t.startsWith('/')) {
    final unit = t.substring(1).trim();
    return switch (unit) {
      'st' || 'styck' || 'st.' => '/ st',
      'kg' => '/ kg',
      'pall' => '/ pall',
      _ => '/ $unit',
    };
  }
  if (RegExp(r'(^|\s)/\s*kg').hasMatch(t) || t.contains('kr / kg')) {
    return '/ kg';
  }
  if (t.contains('pall')) return '/ pall';
  if (t.contains('styck') || RegExp(r'\bst\b').hasMatch(t)) {
    return '/ st';
  }
  if (t.startsWith('per ')) {
    return canonicalPriceUnitSuffix('/ ${t.substring(4).trim()}');
  }
  return '/ ${raw.trim()}';
}

String formatPriceExVatLabel({
  required double? unitPriceExVat,
  String? priceUnitLabel,
}) {
  if (unitPriceExVat == null) return '–';
  final base = formatSekExVat(unitPriceExVat);
  final suffix = canonicalPriceUnitSuffix(priceUnitLabel);
  if (suffix == null) {
    return '$base exkl. moms';
  }
  return '$base exkl. moms $suffix';
}

/// Kort form för tabellkolumn (utan "exkl. moms").
String formatPriceColumn({
  required double? unitPriceExVat,
  String? priceUnitLabel,
}) {
  if (unitPriceExVat == null) return '–';
  final base = formatSekExVat(unitPriceExVat);
  final suffix = canonicalPriceUnitSuffix(priceUnitLabel);
  if (suffix == null) return base;
  return '$base $suffix';
}

/// Om priset är per kg (eller liknande viktvolym) går det inte att summera order.
bool isNonSummablePriceUnit(String? priceUnitLabel) {
  return canonicalPriceUnitSuffix(priceUnitLabel) == '/ kg';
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

  final suffix = canonicalPriceUnitSuffix(priceUnitLabel);

  if (orderUnit == InventoryUnit.piece && (suffix == null || suffix == '/ st')) {
    return unitPriceExVat * quantityToOrder;
  }

  if (suffix == '/ st') {
    final pieces = quantityToPieces(
      quantity: quantityToOrder,
      unit: orderUnit,
      piecesPerPallet: piecesPerPallet,
    );
    if (pieces == null) return null;
    return unitPriceExVat * pieces;
  }

  if (orderUnit == InventoryUnit.pallet) {
    if (suffix == '/ pall') {
      return unitPriceExVat * quantityToOrder;
    }
    final ppp = piecesPerPallet;
    if (suffix == '/ st' && ppp != null && ppp > 0) {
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
