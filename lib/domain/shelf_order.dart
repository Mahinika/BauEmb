/// Naturlig jämförelse av hyllnamn: "H2" före "H10", som gången i lagret.
///
/// Vanlig strängsortering sätter "H10" före "H2" eftersom "1" < "2", och då
/// följer räkningen inte den väg man går. Siffror jämförs därför som tal.
/// Tomt eller saknat hyllnamn hamnar sist.
int compareShelfLabels(String? a, String? b) {
  final left = (a ?? '').trim().toLowerCase();
  final right = (b ?? '').trim().toLowerCase();
  if (left.isEmpty && right.isEmpty) return 0;
  if (left.isEmpty) return 1;
  if (right.isEmpty) return -1;

  var i = 0;
  var j = 0;
  while (i < left.length && j < right.length) {
    final ca = left.codeUnitAt(i);
    final cb = right.codeUnitAt(j);
    if (_isDigit(ca) && _isDigit(cb)) {
      final startA = i;
      final startB = j;
      while (i < left.length && _isDigit(left.codeUnitAt(i))) {
        i++;
      }
      while (j < right.length && _isDigit(right.codeUnitAt(j))) {
        j++;
      }
      final numberA = int.tryParse(left.substring(startA, i)) ?? 0;
      final numberB = int.tryParse(right.substring(startB, j)) ?? 0;
      if (numberA != numberB) return numberA.compareTo(numberB);
      continue;
    }
    if (ca != cb) return ca.compareTo(cb);
    i++;
    j++;
  }
  return (left.length - i).compareTo(right.length - j);
}

bool _isDigit(int codeUnit) => codeUnit >= 0x30 && codeUnit <= 0x39;
