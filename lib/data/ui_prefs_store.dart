import 'database/database.dart';

/// Små lokala UI-val som ska hålla mellan starter, sparade i `syncMeta`.
///
/// Inga schemaändringar och inget som behöver synkas mellan telefonerna.
class UiPrefsStore {
  UiPrefsStore(this.db);

  final AppDatabase db;

  /// Nyckeln i `syncMeta` för valet kort/tabell.
  static const cardViewKey = 'ui:cardView';

  /// `null` när användaren inte valt något: då avgör skärmens bredd.
  Future<bool?> loadCardView() async {
    final rows = await db.select(db.syncMeta).get();
    for (final row in rows) {
      if (row.key == cardViewKey) return row.value == '1';
    }
    return null;
  }

  Future<void> saveCardView({required bool cards}) {
    return db.setMeta(cardViewKey, cards ? '1' : '0');
  }
}
