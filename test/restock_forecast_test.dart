import 'package:bau_emb/domain/consumption.dart';
import 'package:bau_emb/domain/restock_forecast.dart';
import 'package:flutter_test/flutter_test.dart';

const _now = DateTime.utc(2026, 11, 22, 8);

List<ConsumptionSample> _samples(List<(int day, double quantity)> rows) {
  return [
    for (final row in rows)
      ConsumptionSample(
        at: DateTime.utc(2026, 11, row.$1),
        quantity: row.$2,
      ),
  ];
}

void main() {
  test('1000 till 500 på fem dagar ger 100 per dag', () {
    final forecast = forecastFor(
      samples: _samples([(10, 1000), (15, 500)]),
      currentQuantity: 500,
      now: _now,
    );

    expect(forecast.usagePerDay, closeTo(100, 0.001));
    expect(forecast.daysOfCover, 5);
    expect(forecast.reorderInDays, 2);
    expect(forecast.orderNow, isFalse);
    expect(forecast.reorderDate, DateTime.utc(2026, 11, 24));
    expect(forecast.isEmpty, isFalse);
  });

  test('beställ nu när lagret inte räcker till leverans', () {
    final forecast = forecastFor(
      samples: _samples([(10, 1000), (15, 500)]),
      currentQuantity: 200,
      now: _now,
    );

    expect(forecast.daysOfCover, 2);
    expect(forecast.reorderInDays, -1);
    expect(forecast.orderNow, isTrue);
  });

  test('leveranstiden går att ändra', () {
    final forecast = forecastFor(
      samples: _samples([(10, 1000), (15, 500)]),
      currentQuantity: 500,
      leadTimeDays: 5,
      now: _now,
    );

    expect(forecast.reorderInDays, 0);
    expect(forecast.orderNow, isTrue);
  });

  test('leverans mellan räkningarna räknas inte som förbrukning', () {
    // 200 på fyra dagar, sedan leverans, sedan 150 på tre dagar:
    // bara de sjunkande intervallen används, 200/4 = 50 per dag.
    final forecast = forecastFor(
      samples: _samples([(10, 1000), (14, 800), (16, 2000), (19, 1850)]),
      currentQuantity: 1850,
      now: _now,
    );

    expect(forecast.usagePerDay, closeTo(50, 0.001));
    expect(forecast.daysOfCover, 37);
  });

  test('underlag med bara en räkning ger tom prognos', () {
    final forecast = forecastFor(
      samples: _samples([(10, 1000)]),
      currentQuantity: 1000,
      now: _now,
    );

    expect(forecast.isEmpty, isTrue);
    expect(forecast.orderNow, isFalse);
  });

  test('saknat aktuellt antal ger förbrukning men ingen täckning', () {
    final forecast = forecastFor(
      samples: _samples([(10, 1000), (15, 500)]),
      currentQuantity: null,
      now: _now,
    );

    expect(forecast.usagePerDay, closeTo(100, 0.001));
    expect(forecast.daysOfCover, isNull);
    expect(forecast.isEmpty, isTrue);
    expect(forecast.orderNow, isFalse);
  });

  test('noll i lager ger noll dagar och beställ nu', () {
    final forecast = forecastFor(
      samples: _samples([(10, 1000), (15, 500)]),
      currentQuantity: 0,
      now: _now,
    );

    expect(forecast.daysOfCover, 0);
    expect(forecast.reorderInDays, -3);
    expect(forecast.orderNow, isTrue);
  });
}
