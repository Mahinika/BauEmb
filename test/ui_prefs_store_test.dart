import 'package:bau_emb/data/database/database.dart';
import 'package:bau_emb/data/ui_prefs_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late UiPrefsStore store;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = UiPrefsStore(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('inget sparat vyval ger null så bredden får avgöra', () async {
    expect(await store.loadCardView(), isNull);
  });

  test('vyvalet sparas och läses tillbaka', () async {
    await store.saveCardView(cards: true);
    expect(await store.loadCardView(), isTrue);

    await store.saveCardView(cards: false);
    expect(await store.loadCardView(), isFalse);
  });

  test('vyvalet ligger i syncMeta med egen nyckel', () async {
    await store.saveCardView(cards: true);
    final rows = await db.select(db.syncMeta).get();

    final saved = rows.where((row) => row.key == UiPrefsStore.cardViewKey);
    expect(saved.length, 1);
    expect(saved.first.value, '1');
  });
}
