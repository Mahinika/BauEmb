/// Innermått L × B × H i millimeter.
class BoxDimensions {
  const BoxDimensions({
    required this.lengthMm,
    required this.widthMm,
    required this.heightMm,
    this.heightMinMm,
    this.heightMaxMm,
  });

  final int lengthMm;
  final int widthMm;
  final int heightMm;
  final int? heightMinMm;
  final int? heightMaxMm;

  int get volumeMm3 => lengthMm * widthMm * heightMm;

  String get label =>
      '$lengthMm × $widthMm × $heightMm mm';

  /// Höjd som räknas vid passning (variabel höjd: övre gräns).
  int get fitHeightMm => heightMaxMm ?? heightMm;

  /// Höjd för volymjämförelse när lådan rymmer innehållet.
  int volumeHeightFor(int requiredHeightMm) {
    if (heightMaxMm != null && heightMinMm != null) {
      if (requiredHeightMm <= heightMaxMm! &&
          requiredHeightMm >= heightMinMm!) {
        return requiredHeightMm;
      }
      return heightMaxMm!;
    }
    return heightMm;
  }
}

/// Tolka t.ex. `200x200x200`, `200 x 200 x 200`, `200×200×200`.
BoxDimensions? parseDimensionQuery(String raw) {
  final normalized = raw
      .trim()
      .toLowerCase()
      .replaceAll('×', 'x')
      .replaceAll('*', 'x');
  final m = RegExp(
    r'^(\d{2,4})\s*x\s*(\d{2,4})\s*x\s*(\d{2,4})\s*(?:mm)?$',
  ).firstMatch(normalized);
  if (m == null) return null;
  final l = int.parse(m.group(1)!);
  final w = int.parse(m.group(2)!);
  final h = int.parse(m.group(3)!);
  if (l < 1 || w < 1 || h < 1) return null;
  return BoxDimensions(lengthMm: l, widthMm: w, heightMm: h);
}

/// Plockar mått ur produkttexter (Rajapack/Pacson).
BoxDimensions? parseDimensionsFromText(String text) {
  final t = text.replaceAll('×', 'x');

  final lbxh = RegExp(
    r'(?:L\s*)?(\d{2,4})\s*x\s*(\d{2,4})\s*x\s*(\d{2,4})',
    caseSensitive: false,
  ).firstMatch(t);
  if (lbxh != null) {
    return _fromTriple(
      lbxh.group(1)!,
      lbxh.group(2)!,
      lbxh.group(3)!,
      t,
      lbxh.start,
      lbxh.end,
    );
  }

  final lBh = RegExp(
    r'L\s*(\d{2,4})\s*x\s*B\s*(\d{2,4})\s*x\s*H\s*(\d{2,4})',
    caseSensitive: false,
  ).firstMatch(t);
  if (lBh != null) {
    return _fromTriple(
      lBh.group(1)!,
      lBh.group(2)!,
      lBh.group(3)!,
      t,
      lBh.start,
      lBh.end,
    );
  }

  return null;
}

BoxDimensions? _fromTriple(
  String a,
  String b,
  String c,
  String full,
  int start,
  int end,
) {
  final l = int.tryParse(a);
  final w = int.tryParse(b);
  var hPart = c;
  int? hMin;
  int? hMax;
  final slash = RegExp(r'^(\d{2,4})\s*/\s*(\d{2,4})$').firstMatch(c);
  if (slash != null) {
    hMin = int.parse(slash.group(1)!);
    hMax = int.parse(slash.group(2)!);
    hPart = slash.group(2)!;
  } else {
    final dash = RegExp(r'^(\d{2,4})\s*[-–]\s*(\d{2,4})$').firstMatch(c);
    if (dash != null) {
      hMin = int.parse(dash.group(1)!);
      hMax = int.parse(dash.group(2)!);
      hPart = dash.group(2)!;
    }
  }
  final h = int.tryParse(hPart);
  if (l == null || w == null || h == null || l < 1 || w < 1 || h < 1) {
    return null;
  }

  if (hMin == null && hMax == null) {
    final after = full.substring(end);
    final rangeAfter = RegExp(
      r'^\s*[-–/]\s*(\d{2,4})',
    ).firstMatch(after);
    if (rangeAfter != null) {
      final second = int.tryParse(rangeAfter.group(1)!);
      if (second != null) {
        hMin = h < second ? h : second;
        hMax = h > second ? h : second;
      }
    }
  }

  return BoxDimensions(
    lengthMm: l,
    widthMm: w,
    heightMm: h,
    heightMinMm: hMin,
    heightMaxMm: hMax,
  );
}
