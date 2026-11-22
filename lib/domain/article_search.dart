/// Sökning och hyllplats för artiklar.
///
/// Sökningen tål att man skriver "h4" i stället för "Hylla 4", struntar i
/// å/ä/ö och matchar även anteckningarna, som ofta innehåller hyllplatsen.
library;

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

/// Anteckningens rader, utan tomma rader i kanterna.
List<String> _allNoteLines(String? notes) {
  if (notes == null) return const [];
  final lines = notes.split('\n').map((line) => line.trimRight()).toList();
  while (lines.isNotEmpty && lines.first.trim().isEmpty) {
    lines.removeAt(0);
  }
  while (lines.isNotEmpty && lines.last.trim().isEmpty) {
    lines.removeLast();
  }
  return lines;
}

/// Raderna efter hyllplatsraden.
List<String> _noteBodyLines(String? notes) {
  final lines = _allNoteLines(notes);
  if (lines.isEmpty) return const [];
  return lines.skip(1).toList();
}

/// Ny anteckning där [location] är första raden.
///
/// En första rad som innehåller en siffra antas vara en gammal hyllplats och
/// byts ut. Står det fritext där i stället behålls den som en extra rad, så
/// inga noteringar försvinner. Tom hylla tar bort bara hyllplatsraden, och
/// null betyder att anteckningen blir tom.
String? notesWithLocation({required String? notes, required String location}) {
  final trimmed = location.trim();
  final current = articleLocation(notes);
  if (current != null && trimmed == current) return notes;

  final replaces = current != null && RegExp(r'\d').hasMatch(current);
  final body = replaces ? _noteBodyLines(notes) : _allNoteLines(notes);
  final lines = [
    if (trimmed.isNotEmpty) trimmed,
    ...body,
  ];
  final result = lines.join('\n').trim();
  return result.isEmpty ? null : result;
}
