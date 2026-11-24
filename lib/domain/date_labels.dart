/// Datumetiketter i svensk kortform (ISO-liknande, sorterbar).
///
/// Hålls på ett ställe så att historik, artiklar och inventeringar visar samma
/// format. Tider konverteras alltid till lokal tid först.
String formatDate(DateTime value) {
  final local = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)}';
}

String formatDateTime(DateTime value) {
  final local = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${formatDate(local)} ${two(local.hour)}:${two(local.minute)}';
}

/// Klockslag HH:mm i lokal tid.
String formatTime(DateTime value) {
  final local = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.hour)}:${two(local.minute)}';
}

/// Kort stämpel: bara klockslag om det hände i dag, annars datum.
String formatShortStamp(DateTime value, {DateTime? now}) {
  final local = value.toLocal();
  final reference = (now ?? DateTime.now()).toLocal();
  final sameDay = local.year == reference.year &&
      local.month == reference.month &&
      local.day == reference.day;
  return sameDay ? formatTime(local) : formatDate(local);
}

/// "i dag", "i går", "för 3 dagar sedan" – och datum när det ligger längre
/// bort än en vecka. Dagar räknas på kalenderdygn, inte på 24-timmarsklocka,
/// så en räkning klockan 23:50 i går blir "i går" hela dagen i dag.
String formatRelativeDay(DateTime value, {DateTime? now}) {
  final local = value.toLocal();
  final reference = (now ?? DateTime.now()).toLocal();
  // UTC-dygn för aritmetiken: då påverkar sommartidsskiftet inte antalet dagar.
  final day = DateTime.utc(local.year, local.month, local.day);
  final today = DateTime.utc(reference.year, reference.month, reference.day);
  final days = today.difference(day).inDays;
  if (days == 0) return 'i dag';
  if (days == 1) return 'i går';
  if (days > 1 && days < 7) return 'för $days dagar sedan';
  return formatDate(local);
}

const _weekdaysSv = ['mån', 'tis', 'ons', 'tors', 'fre', 'lör', 'sön'];
const _monthsSv = [
  'jan',
  'feb',
  'mar',
  'apr',
  'maj',
  'jun',
  'jul',
  'aug',
  'sep',
  'okt',
  'nov',
  'dec',
];

/// Kort datum med veckodag, t.ex. "ons 25 nov" – lättare att ta till sig än
/// en ren sifferserie vid en beställningsdag.
String formatDateWeekday(DateTime value) {
  final local = value.toLocal();
  return '${_weekdaysSv[local.weekday - 1]} ${local.day} '
      '${_monthsSv[local.month - 1]}';
}
