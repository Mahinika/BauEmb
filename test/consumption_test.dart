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

  test('weeksOfCover utan förbrukning', () {
    expect(weeksOfCover(consumptionPerWeek: null, currentQuantity: 10), isNull);
    expect(weeksOfCover(consumptionPerWeek: 0, currentQuantity: 10), isNull);
    expect(weeksOfCover(consumptionPerWeek: 10, currentQuantity: 0), 0);
  });

  test('targetForWeeks avrundar uppåt', () {
    expect(targetForWeeks(consumptionPerWeek: 2), 16.0);
    expect(targetForWeeks(consumptionPerWeek: 1.3), 11.0);
    expect(targetForWeeks(consumptionPerWeek: 1.3, weeks: 4), 6.0);
  });

  test('targetForWeeks saknar underlag utan förbrukning', () {
    expect(targetForWeeks(consumptionPerWeek: null), isNull);
    expect(targetForWeeks(consumptionPerWeek: 0), isNull);
    expect(targetForWeeks(consumptionPerWeek: -3), isNull);
    expect(targetForWeeks(consumptionPerWeek: 5, weeks: 0), isNull);
  });

  test('targetForWeeks kapas till maxmål', () {
    expect(targetForWeeks(consumptionPerWeek: 1e9), 10000000.0);
    expect(
      targetForWeeks(consumptionPerWeek: 1e9, maxTarget: 50),
      50.0,
    );
  });
}
