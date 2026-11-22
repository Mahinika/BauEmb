import 'package:bau_emb/domain/inventory_unit.dart';
import 'package:bau_emb/domain/supplier.dart';
import 'package:bau_emb/features/inventory/summary_report.dart';
import 'package:bau_emb/strings_sv.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rapporten grupperar per leverantör och tar med beställning', () {
    final text = buildSummaryReport(
      date: DateTime(2026, 11, 22),
      lines: const [
        SummaryReportLine(
          name: 'Låda A',
          sku: '111',
          supplier: Supplier.pacson,
          counted: 120,
          target: 100,
          unit: InventoryUnit.piece,
          orderQuantity: 400,
        ),
        SummaryReportLine(
          name: 'Tejp',
          sku: '222',
          supplier: Supplier.rajapack,
          counted: 10,
          target: 20,
          unit: InventoryUnit.piece,
          orderQuantity: 200,
        ),
      ],
    );

    expect(text, startsWith('${StringsSv.appTitle} · 2026-11-22'));
    // Rajapack först, sedan Pacson – samma ordning som i resten av appen.
    expect(text.indexOf('Rajapack'), lessThan(text.indexOf('Pacson')));
    expect(
      text,
      contains('111\tLåda A\tRäknat 120 styck\tMål 100 styck\tBeställ 400 styck'),
    );
    expect(text, contains('222\tTejp\tRäknat 10 styck\tMål 20 styck'));
  });

  test('okänd leverantör hamnar sist och utan beställning', () {
    final text = buildSummaryReport(
      date: DateTime(2026, 11, 22),
      lines: const [
        SummaryReportLine(
          name: 'Kudde',
          sku: '333',
          supplier: null,
          counted: 5,
          target: 5,
          unit: InventoryUnit.piece,
        ),
      ],
    );

    expect(text, contains(StringsSv.otherSupplier));
    expect(text, isNot(contains(StringsSv.orderThis)));
  });
}
