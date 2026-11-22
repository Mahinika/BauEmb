/// Bygger CSV-text med semikolon som avgränsare (det svensk Excel förväntar
/// sig) och citattecken bara där det behövs.
String buildCsv(List<List<String>> rows) {
  return rows.map(_csvRow).join('\n');
}

String _csvRow(List<String> cells) => cells.map(_csvCell).join(';');

String _csvCell(String value) {
  const quote = '"';
  final needsQuotes = value.contains(';') ||
      value.contains(quote) ||
      value.contains('\n') ||
      value.contains('\r');
  if (!needsQuotes) return value;
  final escaped = value.replaceAll(quote, quote + quote);
  return '$quote$escaped$quote';
}
