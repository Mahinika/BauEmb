import 'dart:convert';

import 'package:bau_emb/data/trash/line_trash_store.dart';
import 'package:bau_emb/data/trash/trash_store.dart' show trashCapacity;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bau_emb/data/database/database.dart';

TrashedLine _line({
  String sessionId = 's1',
  String articleId = 'a1',
  double quantity = 12,
  DateTime? deletedAt,
}) {
  return TrashedLine(
    sessionId: sessionId,
    articleId: articleId,
    articleName: 'Tejp 50 m',
    quantity: quantity,
    unit: 'piece',
    // Färskt datum: listan rensar poster äldre än 30 dagar.
    deletedAt: deletedAt ?? DateTime.now(),
  );
}

void main() {
  group('JSON-kodning', () {
    test('räkningen kan sparas och läsas tillbaka', () {
      final back = trashedLineFromJson(
        jsonEncode(
          trashedLineToJson(_line(deletedAt: DateTime.utc(2026, 1, 4, 10))),
        ),
      );

      expect(back, isNotNull);
      expect(back!.sessionId, 's1');
      expect(back.articleId, 'a1');
      expect(back.articleName, 'Tejp 50 m');
      expect(back.quantity, 12);
      expect(back.unit, 'piece');
      expect(back.deletedAt, DateTime.utc(2026, 1, 4, 10));
      expect(back.metaKey, lineTrashKey('s1', 'a1'));
    });

    test('trasig post ger null i stället för krasch', () {
      expect(trashedLineFromJson('inte json'), isNull);
      expect(trashedLineFromJson('{}'), isNull);
      expect(trashedLineFromJson('{"sessionId":"s1","articleId":"a1"}'), isNull);
    });
  });

  group('lagring', () {
    late AppDatabase db;
    late LineTrashStore store;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      store = LineTrashStore(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('sparad räkning syns i listan och går att hämta', () async {
      await store.save(_line());

      final lines = await store.list();
      expect(lines.length, 1);
      expect(lines.first.articleName, 'Tejp 50 m');

      final entry = await store.entryFor(sessionId: 's1', articleId: 'a1');
      expect(entry?.quantity, 12);
    });

    test('remove och clear tömmer borttagna räkningar', () async {
      await store.save(_line(articleId: 'a1'));
      await store.save(_line(articleId: 'a2'));

      await store.remove(sessionId: 's1', articleId: 'a1');
      expect((await store.list()).map((l) => l.articleId), ['a2']);

      await store.clear();
      expect(await store.list(), isEmpty);
    });

    test('poster äldre än 30 dagar rensas', () async {
      await store.save(
        _line(deletedAt: DateTime.now().subtract(const Duration(days: 31))),
      );
      await store.save(_line(articleId: 'a2'));

      expect(await store.purgeOld(), 1);
      expect((await store.list()).map((l) => l.articleId), ['a2']);
    });

    test('behåller de 50 senast borttagna', () async {
      for (var i = 0; i < trashCapacity + 3; i++) {
        await store.save(_line(articleId: 'a$i'));
      }
      expect((await store.list()).length, trashCapacity);
    });
  });
}
