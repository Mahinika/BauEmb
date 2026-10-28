import 'package:bau_emb/domain/order_suggestion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('brist är mål minus räknat', () {
    final line = suggestOrder(
      targetQuantity: 5,
      countedQuantity: 2,
      manualOrder: false,
    );
    expect(line, isNotNull);
    expect(line!.quantityToOrder, 3);
    expect(line.fromShortage, isTrue);
    expect(line.manual, isFalse);
  });

  test('manuell flagga utan brist beställer hela målet', () {
    final line = suggestOrder(
      targetQuantity: 4,
      countedQuantity: 4,
      manualOrder: true,
    );
    expect(line!.quantityToOrder, 4);
    expect(line.fromShortage, isFalse);
    expect(line.manual, isTrue);
  });

  test('på eller över mål ger ingen automatisk rad', () {
    expect(
      suggestOrder(
        targetQuantity: 3,
        countedQuantity: 3,
        manualOrder: false,
      ),
      isNull,
    );
    expect(
      suggestOrder(
        targetQuantity: 3,
        countedQuantity: 8,
        manualOrder: false,
      ),
      isNull,
    );
    expect(
      suggestOrder(
        targetQuantity: 3,
        countedQuantity: null,
        manualOrder: false,
      ),
      isNull,
    );
  });

  test('manuell flagga med brist använder bristen', () {
    final line = suggestOrder(
      targetQuantity: 10,
      countedQuantity: 6,
      manualOrder: true,
    );
    expect(line!.quantityToOrder, 4);
    expect(line.fromShortage, isTrue);
    expect(line.manual, isTrue);
  });

  test('beställd artikel syns inte på listan', () {
    expect(
      suggestOrder(
        targetQuantity: 10,
        countedQuantity: 2,
        manualOrder: false,
        orderedAt: DateTime(2026),
      ),
      isNull,
    );
  });

  test('tillräcklig räkning rensar manuell flagga', () {
    expect(
      shouldClearManualOrder(
        manualOrder: true,
        targetQuantity: 2,
        countedQuantity: 2,
      ),
      isTrue,
    );
    expect(
      shouldClearManualOrder(
        manualOrder: true,
        targetQuantity: 2,
        countedQuantity: 1,
      ),
      isFalse,
    );
  });
}
