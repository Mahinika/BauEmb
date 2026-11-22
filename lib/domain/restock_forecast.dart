import 'business_days.dart';
import 'consumption.dart';
import 'supplier.dart';

/// Leveranstid för en leverantör.
class LeadTime {
  const LeadTime({required this.days, this.cutoffHour = 10});

  /// Arbetsdagar från avsändning till leverans, räknat konservativt så att
  /// lagret inte tar slut.
  final int days;

  /// Beställningar före den här timmen går iväg samma arbetsdag.
  final int cutoffHour;

  String get label => days == 1 ? '1 arbetsdag' : '$days arbetsdagar';
}

/// Rajapack: 24–48 timmar, räknar med 48 (2 arbetsdagar) för marginal.
const rajapackLeadTime = LeadTime(days: 2);

/// Pacson: 3–4 dagar, räknar med 4 för marginal.
const pacsonLeadTime = LeadTime(days: 4);

LeadTime leadTimeFor(Supplier supplier) =>
    supplier == Supplier.pacson ? pacsonLeadTime : rajapackLeadTime;

/// Prognos för när en artikel behöver beställas.
class RestockForecast {
  const RestockForecast({
    this.usagePerDay,
    this.daysOfCover,
    this.reorderDate,
    this.reorderInDays,
    this.deliveryDate,
    this.orderNow = false,
  });

  /// Förbrukning per dag, null när underlaget är för tunt.
  final double? usagePerDay;

  /// Hur många hela dagar lagret räcker vid nuvarande förbrukning.
  final int? daysOfCover;

  /// Sista arbetsdagen då beställningen måste vara lagd.
  final DateTime? reorderDate;

  /// Kalenderdagar till [reorderDate]. Noll eller negativt = beställ nu.
  final int? reorderInDays;

  /// Tidigaste leverans om beställningen läggs i dag.
  final DateTime? deliveryDate;

  /// Beställningen måste läggas i dag eller tidigare.
  final bool orderNow;

  /// Inget att visa: förbrukning eller aktuellt antal saknas.
  bool get isEmpty => usagePerDay == null || daysOfCover == null;
}

/// Räknar ut förbrukning per dag och när nästa beställning senast ska läggas.
///
/// [leadTime] anger leverantörens leveranstid och klockgräns. Beställningar
/// som läggs efter klockgränsen, eller på en helg, går iväg nästa arbetsdag.
/// Exempel: 1000 → 500 på fem dagar ger 100 per dag; 500 kvar räcker 5 dagar
/// och med Rajapacks 2 arbetsdagar måste beställningen läggas senast
/// motsvarande arbetsdag, annars hinner den inte fram.
RestockForecast forecastFor({
  required List<ConsumptionSample> samples,
  required double? currentQuantity,
  LeadTime leadTime = rajapackLeadTime,
  DateTime? now,
}) {
  final perWeek = consumptionPerWeek(samples);
  if (perWeek == null || perWeek <= 0) return const RestockForecast();

  final perDay = perWeek / 7;
  final current = currentQuantity;
  if (current == null) return RestockForecast(usagePerDay: perDay);

  final reference = now ?? DateTime.now();
  final today = dateOnly(reference);
  final cover = current <= 0 ? 0 : (current / perDay).floor();
  final stockOut = addCalendarDays(today, cover);

  final dispatch = dispatchDay(reference, cutoffHour: leadTime.cutoffHour);
  final reorderDate = latestDispatchDay(stockOut, leadTime);
  final delivery = addBusinessDays(dispatch, leadTime.days);

  return RestockForecast(
    usagePerDay: perDay,
    daysOfCover: cover,
    reorderDate: reorderDate,
    reorderInDays: reorderDate.difference(today).inDays,
    deliveryDate: delivery,
    orderNow: !reorderDate.isAfter(dispatch),
  );
}

/// Nästa arbetsdag då en beställning faktiskt går iväg.
DateTime dispatchDay(DateTime now, {int cutoffHour = 10}) {
  final today = dateOnly(now);
  if (isBusinessDay(today) && now.hour < cutoffHour) return today;
  return nextBusinessDay(today);
}

/// Sista arbetsdag vars leverans hinner fram innan lagret tar slut.
DateTime latestDispatchDay(DateTime stockOut, LeadTime leadTime) {
  var candidate = businessDayOnOrBefore(stockOut);
  for (var i = 0; i <= leadTime.days + 7; i++) {
    final delivery = addBusinessDays(candidate, leadTime.days);
    if (!delivery.isAfter(stockOut)) return candidate;
    candidate = previousBusinessDay(candidate);
  }
  return candidate;
}
