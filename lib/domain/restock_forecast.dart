import 'consumption.dart';

/// Leveranstid i dagar som används när inget annat anges.
const defaultLeadTimeDays = 3;

/// Prognos för när en artikel behöver beställas.
///
/// Bygger på samma underlag som `consumptionPerWeek`: avslutade inventeringar,
/// där ökningar mellan två räkningar tolkas som leverans och hoppas över.
class RestockForecast {
  const RestockForecast({
    this.usagePerDay,
    this.daysOfCover,
    this.reorderInDays,
    this.reorderDate,
  });

  /// Förbrukning per dag, null när underlaget är för tunt.
  final double? usagePerDay;

  /// Hur många hela dagar lagret räcker vid nuvarande förbrukning.
  final int? daysOfCover;

  /// Dagar kvar till beställning. Noll eller negativt betyder "beställ nu".
  final int? reorderInDays;

  /// Datumet då beställningen borde läggas.
  final DateTime? reorderDate;

  /// Lagret tar slut innan en ny leverans hinner fram.
  bool get orderNow => reorderInDays != null && reorderInDays! <= 0;

  /// Inget att visa: förbrukning eller aktuellt antal saknas.
  bool get isEmpty => usagePerDay == null || daysOfCover == null;
}

/// Räknar ut förbrukning per dag och när nästa beställning bör göras.
///
/// [leadTimeDays] är tiden från beställning till leverans. Beställningen ska
/// läggas när lagret räcker precis så länge, alltså
/// `dagar kvar − leveranstid`. Exempel: 1000 → 500 på fem dagar ger
/// 100 per dag, 500 kvar räcker 5 dagar och med 3 dagars leveranstid ska
/// beställningen läggas om 2 dagar.
RestockForecast forecastFor({
  required List<ConsumptionSample> samples,
  required double? currentQuantity,
  int leadTimeDays = defaultLeadTimeDays,
  DateTime? now,
}) {
  final perWeek = consumptionPerWeek(samples);
  if (perWeek == null || perWeek <= 0) return const RestockForecast();

  final perDay = perWeek / 7;
  final current = currentQuantity;
  if (current == null) return RestockForecast(usagePerDay: perDay);

  final cover = current <= 0 ? 0 : (current / perDay).floor();
  final reorderInDays = cover - leadTimeDays;
  final reference = now ?? DateTime.now();
  final today = DateTime(reference.year, reference.month, reference.day);
  return RestockForecast(
    usagePerDay: perDay,
    daysOfCover: cover,
    reorderInDays: reorderInDays,
    reorderDate: today.add(Duration(days: reorderInDays)),
  );
}
