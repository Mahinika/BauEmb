import 'dart:convert';

import 'package:bau_emb/domain/restock_forecast.dart';
import 'package:bau_emb/domain/supplier.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('leveranstid överlever en tur genom json', () {
    const leadTime = LeadTime(days: 3, cutoffHour: 12);
    final parsed = leadTimeFromJson(jsonEncode(leadTimeToJson(leadTime)));

    expect(parsed, isNotNull);
    expect(parsed!.days, 3);
    expect(parsed.cutoffHour, 12);
  });

  test('trasig eller orimlig sparad leveranstid ignoreras', () {
    expect(leadTimeFromJson('inte json'), isNull);
    expect(leadTimeFromJson('[]'), isNull);
    expect(leadTimeFromJson('{"cutoffHour":10}'), isNull);
    expect(leadTimeFromJson('{"days":"2","cutoffHour":10}'), isNull);
    expect(leadTimeFromJson('{"days":31,"cutoffHour":10}'), isNull);
    expect(leadTimeFromJson('{"days":-1,"cutoffHour":10}'), isNull);
    expect(leadTimeFromJson('{"days":2,"cutoffHour":24}'), isNull);
  });

  test('standardvärden används när inget sparats', () {
    final leadTimes = leadTimesFromMeta(const {});

    expect(leadTimes[Supplier.rajapack]!.days, 2);
    expect(leadTimes[Supplier.pacson]!.days, 4);
    expect(leadTimes[Supplier.rajapack]!.cutoffHour, 10);
  });

  test('sparad leveranstid slår igenom per leverantör', () {
    final leadTimes = leadTimesFromMeta({
      leadTimeStorageKey(Supplier.pacson): jsonEncode(
        leadTimeToJson(const LeadTime(days: 6, cutoffHour: 9)),
      ),
    });

    expect(leadTimes[Supplier.pacson]!.days, 6);
    expect(leadTimes[Supplier.pacson]!.cutoffHour, 9);
    // Den andra leverantören behåller sitt standardvärde.
    expect(leadTimes[Supplier.rajapack]!.days, 2);
  });

  test('förslag på beställningsmängd täcker leveranstid och två veckor', () {
    const forecast = RestockForecast(usagePerDay: 100, daysOfCover: 2);

    // 100 per dag i (4 arbetsdagar + 14 dagar) = 1800, minus 200 i lager.
    final suggested = suggestedOrderQuantity(
      forecast: forecast,
      currentQuantity: 200,
      leadTime: pacsonLeadTime,
    );

    expect(suggested, 1600);
  });

  test('inget förslag när lagret räcker', () {
    const forecast = RestockForecast(usagePerDay: 10, daysOfCover: 300);

    expect(
      suggestedOrderQuantity(
        forecast: forecast,
        currentQuantity: 5000,
        leadTime: pacsonLeadTime,
      ),
      isNull,
    );
  });

  test('inget förslag utan förbrukningsunderlag', () {
    const forecast = RestockForecast();

    expect(
      suggestedOrderQuantity(
        forecast: forecast,
        currentQuantity: 0,
        leadTime: rajapackLeadTime,
      ),
      isNull,
    );
  });

  test('förslaget avrundas uppåt till hela enheter', () {
    const forecast = RestockForecast(usagePerDay: 3.5, daysOfCover: 1);

    // 3,5 × 18 = 63, minus 0 i lager.
    expect(
      suggestedOrderQuantity(
        forecast: forecast,
        currentQuantity: 0,
        leadTime: pacsonLeadTime,
      ),
      63,
    );
  });
}
