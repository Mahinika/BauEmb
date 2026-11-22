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

  test('parseQuantityInput accepts comma and spaces', () {
    expect(parseQuantityInput('40'), 40);
    expect(parseQuantityInput('12,5'), 12.5);
    expect(parseQuantityInput('1 200,5'), 1200.5);
    expect(parseQuantityInput('1\u00A0200'), 1200);
    expect(parseQuantityInput(' 0 '), 0);
  });

  test('parseQuantityInput rejects junk and blanks', () {
    expect(parseQuantityInput(null), isNull);
    expect(parseQuantityInput(''), isNull);
    expect(parseQuantityInput('   '), isNull);
    expect(parseQuantityInput('tolv'), isNull);
    expect(parseQuantityInput('1,2,3'), isNull);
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
