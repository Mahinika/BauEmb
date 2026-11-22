import 'package:bau_emb/domain/consumption.dart';
import 'package:bau_emb/domain/restock_forecast.dart';
import 'package:flutter_test/flutter_test.dart';

// November 2026: 23 = måndag, 25 = onsdag, 27 = fredag, 28 = lördag.
const _mondayMorning = DateTime.utc(2026, 11, 23, 8);
const _mondayAfterCutoff = DateTime.utc(2026, 11, 23, 11);
DateTime _d(int day, [int month = 11]) => DateTime.utc(2026, month, day);

List<ConsumptionSample> _hundredPerDay() => [
      ConsumptionSample(at: DateTime.utc(2026, 11, 10), quantity: 1000),
      ConsumptionSample(at: DateTime.utc(2026, 11, 15), quantity: 500),
    ];

void main() {
  test('500 kvar vid 100 per dag räcker fem dagar', () {
    final forecast = forecastFor(
      samples: _hundredPerDay(),
      currentQuantity: 500,
      leadTime: rajapackLeadTime,
      now: _mondayMorning,
    );

    expect(forecast.usagePerDay, closeTo(100, 0.001));
    expect(forecast.daysOfCover, 5);
    expect(forecast.orderNow, isFalse);
    // Lagret tar slut lördag 28 nov. Med 2 arbetsdagar hinner sista
    // beställningen vara onsdag 25 nov.
    expect(forecast.reorderDate, _d(25));
    expect(forecast.reorderInDays, 2);
    expect(forecast.deliveryDate, _d(25));
  });

  test('beställning efter klockan 10 går iväg nästa arbetsdag', () {
    final forecast = forecastFor(
      samples: _hundredPerDay(),
      currentQuantity: 500,
      leadTime: rajapackLeadTime,
      now: _mondayAfterCutoff,
    );

    // Avsändning tisdag 24 + 2 arbetsdagar = torsdag 26.
    expect(forecast.deliveryDate, _d(26));
    expect(forecast.reorderDate, _d(25));
    expect(forecast.orderNow, isFalse);
  });

  test('beställ nu när leveransen inte hinner fram', () {
    final forecast = forecastFor(
      samples: _hundredPerDay(),
      currentQuantity: 200,
      leadTime: rajapackLeadTime,
      now: _mondayMorning,
    );

    expect(forecast.daysOfCover, 2);
    expect(forecast.orderNow, isTrue);
    expect(forecast.reorderDate, _d(23));
    expect(forecast.reorderInDays, 0);
  });

  test('pacson har längre leveranstid och kräver tidigare beställning', () {
    final forecast = forecastFor(
      samples: _hundredPerDay(),
      currentQuantity: 1000,
      leadTime: pacsonLeadTime,
      now: _mondayMorning,
    );

    // Tar slut torsdag 3 dec, 4 arbetsdagar ger sista beställningsdag fredag 27.
    expect(forecast.daysOfCover, 10);
    expect(forecast.reorderDate, _d(27));
    expect(forecast.reorderInDays, 4);
    expect(forecast.orderNow, isFalse);
    expect(forecast.deliveryDate, _d(27));
  });

  test('på helgen går beställningen iväg på måndag', () {
    final forecast = forecastFor(
      samples: _hundredPerDay(),
      currentQuantity: 500,
      leadTime: rajapackLeadTime,
      now: const DateTime.utc(2026, 11, 21, 9),
    );

    expect(forecast.deliveryDate, _d(25));
    expect(forecast.orderNow, isFalse);
  });

  test('leverans mellan räkningarna räknas inte som förbrukning', () {
    final forecast = forecastFor(
      samples: [
        ConsumptionSample(at: DateTime.utc(2026, 11, 10), quantity: 1000),
        ConsumptionSample(at: DateTime.utc(2026, 11, 14), quantity: 800),
        ConsumptionSample(at: DateTime.utc(2026, 11, 16), quantity: 2000),
        ConsumptionSample(at: DateTime.utc(2026, 11, 19), quantity: 1850),
      ],
      currentQuantity: 1850,
      leadTime: rajapackLeadTime,
      now: _mondayMorning,
    );

    expect(forecast.usagePerDay, closeTo(50, 0.001));
    expect(forecast.daysOfCover, 37);
    expect(forecast.orderNow, isFalse);
  });

  test('tomt lager ger beställ nu', () {
    final forecast = forecastFor(
      samples: _hundredPerDay(),
      currentQuantity: 0,
      leadTime: rajapackLeadTime,
      now: _mondayMorning,
    );

    expect(forecast.daysOfCover, 0);
    expect(forecast.orderNow, isTrue);
  });

  test('underlag med bara en räkning ger tom prognos', () {
    final forecast = forecastFor(
      samples: [ConsumptionSample(at: DateTime.utc(2026, 11, 10), quantity: 1000)],
      currentQuantity: 1000,
      now: _mondayMorning,
    );

    expect(forecast.isEmpty, isTrue);
    expect(forecast.orderNow, isFalse);
  });

  test('saknat aktuellt antal ger förbrukning men ingen täckning', () {
    final forecast = forecastFor(
      samples: _hundredPerDay(),
      currentQuantity: null,
      now: _mondayMorning,
    );

    expect(forecast.usagePerDay, closeTo(100, 0.001));
    expect(forecast.daysOfCover, isNull);
    expect(forecast.isEmpty, isTrue);
    expect(forecast.orderNow, isFalse);
  });

  test('leverantörens klockgräns följer med i prognosen', () {
    expect(rajapackLeadTime.label, '2 arbetsdagar');
    expect(pacsonLeadTime.label, '4 arbetsdagar');
    expect(rajapackLeadTime.cutoffHour, 10);
    expect(pacsonLeadTime.cutoffHour, 10);
  });

  test('förväntad leverans räknas från klockgränsen i arbetsdagar', () {
    // Måndag 23 nov före klockan 10 är allt iväg samma dag.
    expect(
      expectedDelivery(orderedAt: _mondayMorning, leadTime: pacsonLeadTime),
      _d(27),
    );
    // Efter klockan 10 går det iväg tisdag 24 och framme måndag 30.
    expect(
      expectedDelivery(orderedAt: _mondayAfterCutoff, leadTime: pacsonLeadTime),
      _d(30),
    );
    // Lördag 28 nov blir avsändning måndag 30, framme onsdag 2 december.
    expect(
      expectedDelivery(
        orderedAt: DateTime.utc(2026, 11, 28, 9),
        leadTime: rajapackLeadTime,
      ),
      DateTime.utc(2026, 12, 2),
    );
  });
}
