/// Skillnaden för en artikel mellan två inventeringar.
///
/// Null betyder att artikeln inte räknades i den inventeringen.
class SessionDiff {
  const SessionDiff({required this.articleId, this.before, this.after});

  final String articleId;
  final double? before;
  final double? after;

  /// Räknad nu men inte förra gången.
  bool get isNew => before == null && after != null;

  /// Räknades förra gången men inte nu.
  bool get isRemoved => before != null && after == null;

  double? get delta {
    final from = before;
    final to = after;
    if (from == null || to == null) return null;
    return to - from;
  }
}

/// Jämför två inventeringar (artikel-id → räknat antal).
///
/// Artiklar som räknats lika hoppas över — kvar blir det som faktiskt rörde
/// sig, största ändringen först. Skillnader under [tolerance] räknas som lika
/// så att flyttalsbrus inte skapar falska träffar.
List<SessionDiff> compareSessionCounts({
  required Map<String, double> before,
  required Map<String, double> after,
  double tolerance = 0.0001,
}) {
  final ids = <String>{...before.keys, ...after.keys};
  final diffs = <SessionDiff>[];
  for (final id in ids) {
    final from = before[id];
    final to = after[id];
    if (from == null && to == null) continue;
    if (from != null && to != null && (from - to).abs() <= tolerance) continue;
    diffs.add(SessionDiff(articleId: id, before: from, after: to));
  }
  diffs.sort((a, b) {
    // Nya artiklar är det man letar efter först, sedan borttagna.
    final byRank = _rank(a).compareTo(_rank(b));
    if (byRank != 0) return byRank;
    final bySize = (b.delta?.abs() ?? 0).compareTo(a.delta?.abs() ?? 0);
    if (bySize != 0) return bySize;
    return a.articleId.compareTo(b.articleId);
  });
  return diffs;
}

int _rank(SessionDiff diff) {
  if (diff.isNew) return 0;
  if (diff.isRemoved) return 1;
  return 2;
}
