/// En rad i räkningslistan: antingen en hyllrubrik eller en artikel.
class ShelfRow {
  const ShelfRow.header({
    required this.shelf,
    required this.counted,
    required this.total,
  }) : articleIndex = null;

  const ShelfRow.article(this.articleIndex)
      : shelf = null,
        counted = 0,
        total = 0;

  /// Hyllans namn på en rubrikrad, annars null.
  final String? shelf;

  /// Index i artikellistan på en artikelrad, annars null.
  final int? articleIndex;

  /// Räknade artiklar i blocket (används bara på rubriker).
  final int counted;

  /// Artiklar i blocket (används bara på rubriker).
  final int total;

  bool get isHeader => articleIndex == null;
}

/// Delar upp räkningslistan i hyllblock: en rubrik per hylla, följd av
/// artiklarna på den hyllan.
///
/// Ordningen inom varje block är den ordning artiklarna kom in i, så den
/// sortering användaren valt gäller kvar. Artiklar utan hyllplats hamnar sist
/// under [unplacedLabel].
///
/// Står allt på samma hylla (eller saknar hylla) blir listan platt – då
/// tillför rubrikerna ingenting.
List<ShelfRow> shelfRowsFor({
  required int articleCount,
  required String? Function(int index) locationOf,
  required bool Function(int index) isCounted,
  String unplacedLabel = 'Utan hylla',
}) {
  if (articleCount <= 0) return const [];

  final labels = <String>[];
  final byLabel = <String, List<int>>{};
  for (var i = 0; i < articleCount; i++) {
    final raw = locationOf(i)?.trim();
    final label = (raw == null || raw.isEmpty) ? unplacedLabel : raw;
    final list = byLabel.putIfAbsent(label, () {
      labels.add(label);
      return <int>[];
    });
    list.add(i);
  }

  // Rubriker behövs bara när det finns något att skilja på.
  if (labels.length < 2) {
    return [for (var i = 0; i < articleCount; i++) ShelfRow.article(i)];
  }

  // "Utan hylla" sist: det är resten man tar när hyllorna är avprickade.
  final ordered = [
    for (final label in labels)
      if (label != unplacedLabel) label,
    if (labels.contains(unplacedLabel)) unplacedLabel,
  ];

  final rows = <ShelfRow>[];
  for (final label in ordered) {
    final indices = byLabel[label]!;
    rows.add(
      ShelfRow.header(
        shelf: label,
        counted: indices.where(isCounted).length,
        total: indices.length,
      ),
    );
    rows.addAll(indices.map(ShelfRow.article));
  }
  return rows;
}

/// En hylla och vilka artiklar (index i listan) som ligger på den.
class ShelfGroup {
  const ShelfGroup({required this.shelf, required this.articleIndexes});

  final String shelf;
  final List<int> articleIndexes;

  int countedCount(bool Function(int index) isCounted) =>
      articleIndexes.where(isCounted).length;

  bool isDone(bool Function(int index) isCounted) =>
      countedCount(isCounted) == articleIndexes.length;
}

/// Hyllorna i listans ordning, med sina artikelindex.
///
/// Tom lista när allt ligger på samma hylla (eller saknar hylla) – då finns
/// inget att hoppa mellan.
List<ShelfGroup> shelfGroupsFor({
  required int articleCount,
  required String? Function(int index) locationOf,
  String unplacedLabel = 'Utan hylla',
}) {
  final order = <String>[];
  final byLabel = <String, List<int>>{};
  for (var i = 0; i < articleCount; i++) {
    final raw = locationOf(i)?.trim();
    final label = (raw == null || raw.isEmpty) ? unplacedLabel : raw;
    byLabel.putIfAbsent(label, () {
      order.add(label);
      return <int>[];
    }).add(i);
  }
  if (order.length < 2) return const [];
  return [
    for (final label in [
      ...order.where((label) => label != unplacedLabel),
      if (order.contains(unplacedLabel)) unplacedLabel,
    ])
      ShelfGroup(shelf: label, articleIndexes: byLabel[label]!),
  ];
}
