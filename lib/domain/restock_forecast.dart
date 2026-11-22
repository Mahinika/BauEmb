import 'dart:convert';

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

/// Standardleveranstider när inget annat sparats i inställningarna.
const defaultLeadTimes = <Supplier, LeadTime>{
  Supplier.rajapack: rajapackLeadTime,
  Supplier.pacson: pacsonLeadTime,
};

LeadTime leadTimeFor(Supplier supplier) =>
    supplier == Supplier.pacson ? pacsonLeadTime : rajapackLeadTime;

/// Nyckeln i `syncMeta` där en leverantörs leveranstid sparas.
String leadTimeStorageKey(Supplier supplier) => 'leadTime:${supplier.name}';

Map<String, Object?> leadTimeToJson(LeadTime leadTime) => {
      'days': leadTime.days,
      'cutoffHour': leadTime.cutoffHour,
    };

/// Null när posten är trasig eller orimlig, så en felaktig rad aldrig ger en
/// konstig prognos.
LeadTime? leadTimeFromJson(String value) {
  Object? decoded;
  try {
    decoded = jsonDecode(value);
  } catch (_) {
    return null;
  }
  if (decoded is! Map) return null;
  final days = decoded['days'];
  final cutoffHour = decoded['cutoffHour'];
  if (days is! int || cutoffHour is! int) return null;
  if (days < 0 || days > 30) return null;
  if (cutoffHour < 0 || cutoffHour > 23) return null;
  return LeadTime(days: days, cutoffHour: cutoffHour);
}

/// Leveranstider från `syncMeta`, med standardvärden för det som saknas.
Map<Supplier, LeadTime> leadTimesFromMeta(Map<String, String> rows) {
  final result = <Supplier, LeadTime>{...defaultLeadTimes};
  for (final supplier in Supplier.values) {
    final raw = rows[leadTimeStorageKey(supplier)];
    if (raw == null) continue;
    final parsed = leadTimeFromJson(raw);
    if (parsed != null) result[supplier] = parsed;
  }
  return result;
}

/// Förväntad leveransdag för en beställning som lades [orderedAt].
///
/// Beställningar efter klockgränsen (och på helger) går iväg nästa arbetsdag,
/// och leveransen landar [LeadTime.days] arbetsdagar senare.
DateTime expectedDelivery({
  required DateTime orderedAt,
  required LeadTime leadTime,
}) {
  return addBusinessDays(
    dispatchDay(orderedAt, cutoffHour: leadTime.cutoffHour),
    leadTime.days,
  );
}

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

/// Hur många dagar lagret ska räcka efter leverans, som standard.
const defaultOrderCoverDays = 14;

/// Föreslagen beställningsmängd så att lagret räcker [coverDays] dagar efter
/// att leveransen kommit.
///
/// Null när det inte behövs någon beställning (lagret räcker ändå).
double? suggestedOrderQuantity({
  required RestockForecast forecast,
  required double? currentQuantity,
  required LeadTime leadTime,
  int coverDays = defaultOrderCoverDays,
  double maxQuantity = 10000000,
}) {
  final perDay = forecast.usagePerDay;
  final current = currentQuantity;
  if (perDay == null || perDay <= 0 || current == null) return null;
  final need = perDay * (leadTime.days + coverDays) - current;
  if (need <= 0) return null;
  final rounded = need.ceilToDouble();
  return rounded > maxQuantity ? maxQuantity : rounded;
}
