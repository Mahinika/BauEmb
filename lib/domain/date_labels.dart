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
