import 'package:drift/drift.dart';

import '../../domain/pending_delete.dart';
import '../database/database.dart';

/// Väntande raderingar, lagrade i `syncMeta` så att de överlever omstart.
///
/// En rad som tagits bort offline finns kvar på servern. Utan den här kön ser
/// nästa merge att servern har raden och återuppstår den lokalt — den raderade
/// varan dyker upp igen. Med kön behandlas raderingen som en tombstone tills
/// servern har accepterat den.
class PendingDeletesStore {
  PendingDeletesStore(this.db);

  final AppDatabase db;

  Future<List<PendingDelete>> load() async {
    final rows = await (db.select(db.syncMeta)
          ..where((t) => t.key.like('$pendingDeletePrefix%')))
        .get();
    return parsePendingDeletes({
      for (final row in rows) row.key: row.value,
    });
  }

  Future<void> record(PendingDelete pending) {
    return db.setMeta(pending.metaKey, pending.deletedAt.toIso8601String());
  }

  Future<void> remove(PendingDelete pending) async {
    await (db.delete(db.syncMeta)
          ..where((t) => t.key.equals(pending.metaKey)))
        .go();
  }
}
