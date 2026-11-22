import '../../domain/date_labels.dart';
import '../../domain/inventory_math.dart';
import '../../domain/inventory_unit.dart';
import '../../domain/supplier.dart';
import '../../strings_sv.dart';

/// En rad i texten som delas efter en inventering.
class SummaryReportLine {
  const SummaryReportLine({
    required this.name,
    required this.sku,
    required this.supplier,
    required this.counted,
    required this.target,
    required this.unit,
    this.orderQuantity,
  });

  final String name;
  final String sku;

  /// `null` när artikelns leverantör inte känns igen.
  final Supplier? supplier;
  final double counted;
  final double target;
  final InventoryUnit unit;
  final double? orderQuantity;
}

/// Färdig text att klistra in i mejl eller dela med leverantören: en sektion
/// per leverantör med artikelnr, namn, räknat, mål och eventuell beställning.
String buildSummaryReport({
  required List<SummaryReportLine> lines,
  required DateTime date,
}) {
  final buffer = StringBuffer()
    ..writeln('${StringsSv.appTitle} · ${formatDate(date)}');

  for (final supplier in [...Supplier.values, null]) {
    final group = lines.where((line) => line.supplier == supplier).toList();
    if (group.isEmpty) continue;
    buffer
      ..writeln()
      ..writeln(supplier?.labelSv ?? StringsSv.otherSupplier);
    for (final line in group) {
      final parts = <String>[
        line.sku,
        line.name,
        '${StringsSv.counted} ${formatQuantity(line.counted, line.unit)}',
        '${StringsSv.target} ${formatQuantity(line.target, line.unit)}',
      ];
      final quantity = line.orderQuantity;
      if (quantity != null && quantity > 0) {
        parts.add('${StringsSv.orderThis} ${formatQuantity(quantity, line.unit)}');
      }
      buffer.writeln(parts.join('\t'));
    }
  }
  return buffer.toString().trim();
}
