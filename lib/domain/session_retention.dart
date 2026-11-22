/// Hur många månader avslutade inventeringar sparas som standard.
const defaultRetentionMonths = 12;

/// Tidpunkten före vilken avslutade inventeringar får rensas.
///
/// Månadsdagen kläms till månadens sista dag, så 31 mars minus en månad blir
/// 28 februari i stället för att rinna över till mars.
DateTime retentionCutoff(DateTime now, {int months = defaultRetentionMonths}) {
  final month = DateTime(now.year, now.month - months, 1);
  final lastDay = DateTime(month.year, month.month + 1, 0).day;
  final day = now.day > lastDay ? lastDay : now.day;
  return DateTime(month.year, month.month, day);
}

/// Id:n för avslutade inventeringar som är äldre än [cutoff], äldst först.
///
/// Pågående inventeringar (`completedAt == null`) rörs aldrig.
List<String> sessionsOlderThan(
  Iterable<({String id, DateTime? completedAt})> sessions,
  DateTime cutoff,
) {
  final older = <({String id, DateTime when})>[];
  for (final session in sessions) {
    final completedAt = session.completedAt;
    if (completedAt == null) continue;
    if (!completedAt.isBefore(cutoff)) continue;
    older.add((id: session.id, when: completedAt));
  }
  older.sort((a, b) => a.when.compareTo(b.when));
  return [for (final entry in older) entry.id];
}
