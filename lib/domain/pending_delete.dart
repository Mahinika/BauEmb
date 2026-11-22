const pendingDeletePrefix = 'pendingDelete:';

/// Raderingsslag som kan ligga och vänta på uppkoppling.
const articleDeleteKind = 'article';
const lineDeleteKind = 'line';

/// En hel inventering som raderats (används av rensningen av gamla sessioner).
const sessionDeleteKind = 'session';

/// En radering som gjorts lokalt men ännu inte nått servern.
class PendingDelete {
  const PendingDelete({
    required this.kind,
    required this.id,
    required this.deletedAt,
  });

  /// [articleDeleteKind] eller [lineDeleteKind].
  final String kind;

  /// Artikel-id, eller dokument-id för en inventeringsrad.
  final String id;

  final DateTime deletedAt;

  String get metaKey => pendingDeleteKey(kind, id);
}

String pendingDeleteKey(String kind, String id) => '$pendingDeletePrefix$kind:$id';

/// Tolkar en `syncMeta`-nyckel. Null när nyckeln inte är en väntande radering.
({String kind, String id})? parsePendingDeleteKey(String key) {
  if (!key.startsWith(pendingDeletePrefix)) return null;
  final rest = key.substring(pendingDeletePrefix.length);
  final separator = rest.indexOf(':');
  if (separator <= 0 || separator == rest.length - 1) return null;
  final kind = rest.substring(0, separator);
  if (kind != articleDeleteKind &&
      kind != lineDeleteKind &&
      kind != sessionDeleteKind) {
    return null;
  }
  return (kind: kind, id: rest.substring(separator + 1));
}

/// Plockar ut de väntande raderingarna ur en nyckel/värde-tabell.
///
/// Poster med trasigt datum hoppas över i stället för att krascha synken.
List<PendingDelete> parsePendingDeletes(Map<String, String> rows) {
  final result = <PendingDelete>[];
  for (final entry in rows.entries) {
    final parsed = parsePendingDeleteKey(entry.key);
    if (parsed == null) continue;
    final deletedAt = DateTime.tryParse(entry.value);
    if (deletedAt == null) continue;
    result.add(
      PendingDelete(kind: parsed.kind, id: parsed.id, deletedAt: deletedAt),
    );
  }
  result.sort((a, b) => a.deletedAt.compareTo(b.deletedAt));
  return result;
}
