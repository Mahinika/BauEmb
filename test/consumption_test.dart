import 'package:bau_emb/domain/consumption.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('consumptionPerWeek skips delivery spikes', () {
    final rate = consumptionPerWeek([
      ConsumptionSample(at: DateTime(2026, 1, 1), quantity: 100),
      ConsumptionSample(at: DateTime(2026, 1, 8), quantity: 80),
      ConsumptionSample(at: DateTime(2026, 1, 15), quantity: 120),
    ]);
    expect(rate, closeTo(20, 0.01));
  });

  test('weeksOfCover rounds down', () {
    expect(
      weeksOfCover(consumptionPerWeek: 10, currentQuantity: 25),
      2,
    );
  });
}
