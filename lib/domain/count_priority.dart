import 'restock_forecast.dart';

/// En artikel som borde inventeras, med hur många dagar lagret beräknas räcka.
class CountPriority<T> {
  const CountPriority({
    required this.item,
    required this.daysLeft,
    required this.forecast,
  });

  final T item;

  /// Dagar innan lagret tar slut enligt prognosen. 0 = tar slut i dag.
  final int daysLeft;

  final RestockForecast forecast;

  /// Lagret är slut eller tar slut i dag – då är det bråttom.
  bool get isUrgent => daysLeft <= 2;
}

/// Rankar artiklar efter när lagret tar slut: den som tar slut först borde
/// inventeras först, eftersom det är där siffrorna gör mest nytta.
///
/// Artiklar utan prognos (för lite historik eller inget räknat antal) hoppas
/// över – de går inte att rangordna utan att gissa. Lika många dagar sorteras
/// på id så att ordningen blir densamma varje gång.
List<CountPriority<T>> rankByRunningOut<T>({
  required Iterable<T> items,
  required String Function(T) idOf,
  required Map<String, RestockForecast> forecasts,
  int? maxDaysLeft,
}) {
  final result = <CountPriority<T>>[];
  for (final item in items) {
    final forecast = forecasts[idOf(item)];
    final daysLeft = forecast?.daysOfCover;
    if (forecast == null || daysLeft == null) continue;
    if (maxDaysLeft != null && daysLeft > maxDaysLeft) continue;
    result.add(
      CountPriority(item: item, daysLeft: daysLeft, forecast: forecast),
    );
  }
  result.sort((a, b) {
    final byDays = a.daysLeft.compareTo(b.daysLeft);
    if (byDays != 0) return byDays;
    return idOf(a.item).compareTo(idOf(b.item));
  });
  return result;
}
