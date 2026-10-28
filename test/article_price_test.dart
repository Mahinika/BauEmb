import 'package:bau_emb/domain/article_price.dart';
import 'package:bau_emb/domain/inventory_unit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formatSekExVat uses Swedish grouping and decimals', () {
    expect(formatSekExVat(3765), '3 765 kr');
    expect(formatSekExVat(40.59), '40,59 kr');
  });

  test('formatPriceColumn normalizes unit suffix', () {
    expect(
      formatPriceColumn(unitPriceExVat: 22, priceUnitLabel: 'per styck'),
      '22 kr / st',
    );
    expect(
      formatPriceColumn(unitPriceExVat: 8.59, priceUnitLabel: '/ st'),
      '8,59 kr / st',
    );
  });

  test('orderLineTotalExVat for piece-priced lines', () {
    final total = orderLineTotalExVat(
      unitPriceExVat: 10,
      priceUnitLabel: 'per styck',
      quantityToOrder: 3,
      orderUnit: InventoryUnit.piece,
      piecesPerPallet: null,
    );
    expect(total, 30);
  });

  test('orderLineTotalExVat for pallet with pieces per pallet', () {
    final total = orderLineTotalExVat(
      unitPriceExVat: 2,
      priceUnitLabel: 'per styck',
      quantityToOrder: 2,
      orderUnit: InventoryUnit.pallet,
      piecesPerPallet: 100,
    );
    expect(total, 400);
  });

  test('orderLineTotalExVat skips per kg', () {
    expect(
      orderLineTotalExVat(
        unitPriceExVat: 40.59,
        priceUnitLabel: '/ kg',
        quantityToOrder: 5,
        orderUnit: InventoryUnit.piece,
        piecesPerPallet: null,
      ),
      isNull,
    );
  });

  test('summarizeOrderLinePrices', () {
    final summary = summarizeOrderLinePrices([
      const OrderLinePriceInput(
        unitPriceExVat: 10,
        priceUnitLabel: 'per styck',
        quantityToOrder: 2,
        orderUnit: InventoryUnit.piece,
        piecesPerPallet: null,
      ),
      const OrderLinePriceInput(
        unitPriceExVat: 5,
        priceUnitLabel: '/ kg',
        quantityToOrder: 1,
        orderUnit: InventoryUnit.piece,
        piecesPerPallet: null,
      ),
    ]);
    expect(summary.totalExVat, 20);
    expect(summary.summedLineCount, 1);
    expect(summary.skippedLineCount, 1);
  });
}
