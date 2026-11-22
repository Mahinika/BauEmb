/// Sökning och hyllplats för artiklar.
///
/// Sökningen tål att man skriver "h4" i stället för "Hylla 4", struntar i
/// å/ä/ö och matchar även anteckningarna, som ofta innehåller hyllplatsen.

/// Förkortningar som gör korta sökord användbara i lagret.
const _shortcuts = {
  'hyllan': 'h',
  'hylla': 'h',
  'gång': 'g',
  'gang': 'g',
  'sektion': 's',
};

/// Gemener, förkortade ord och bara bokstäver/siffror kvar.
String _squash(String value) {
  var lower = value.toLowerCase();
  for (final entry in _shortcuts.entries) {
    lower = lower.replaceAll(entry.key, entry.value);
  }
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final char = String.fromCharCode(rune);
    if ((rune >= 97 && rune <= 122) || (rune >= 48 && rune <= 57)) {
      buffer.write(char);
    } else if (char == 'å' || char == 'ä') {
      buffer.write('a');
    } else if (char == 'ö') {
      buffer.write('o');
    }
  }
  return buffer.toString();
}

/// Sant när [query] matchar namn, artikelnummer eller hyllplats.
bool articleMatchesQuery({
  required String name,
  required String sku,
  required String? notes,
  required String query,
}) {
  final needle = _squash(query);
  if (needle.isEmpty) return true;
  if (_squash(name).contains(needle)) return true;
  if (_squash(sku).contains(needle)) return true;
  final note = notes;
  if (note != null && _squash(note).contains(needle)) return true;
  return false;
}

/// Första raden i artikelns anteckning, eller null när den saknas. Används som
/// hyllplats i korten.
String? articleLocation(String? notes) {
  final trimmed = notes?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  final firstLine = trimmed.split('\n').first.trim();
  return firstLine.isEmpty ? null : firstLine;
}
