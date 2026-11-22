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
