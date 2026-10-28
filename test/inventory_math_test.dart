import 'package:bau_emb/domain/inventory_math.dart';
import 'package:bau_emb/domain/inventory_unit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('inventoryDelta subtracts target', () {
    expect(
      inventoryDelta(targetQuantity: 5, countedQuantity: 3),
      -2,
    );
  });

  test('quantityToPieces converts pallets', () {
    expect(
      quantityToPieces(
        quantity: 2,
        unit: InventoryUnit.pallet,
        piecesPerPallet: 240,
      ),
      480,
    );
  });

  test('formatDelta includes sign', () {
    expect(formatDelta(3, InventoryUnit.piece), '+3 styck');
    expect(formatDelta(-1, InventoryUnit.pallet), '-1 pall');
  });

  test('formatOrderQuantityLabel adds pallet hint for large piece orders', () {
    expect(
      formatOrderQuantityLabel(
        quantity: 5778,
        unit: InventoryUnit.piece,
        piecesPerPallet: 3840,
      ),
      '5778 styck · ca 1,5 pall',
    );
  });
}
