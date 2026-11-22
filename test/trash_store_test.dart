import 'dart:convert';

import 'package:bau_emb/data/database/database.dart';
import 'package:bau_emb/data/trash/trash_store.dart';
import 'package:flutter_test/flutter_test.dart';

Article _article() => Article(
      id: 'a1',
      supplier: 'bauhaus',
      sku: '12345',
      name: 'Tejp 50 m',
      unit: 'piece',
      targetQuantity: 20,
      piecesPerPallet: 50,
      unitPriceExVat: 12.5,
      priceUnitLabel: 'st',
      sortOrder: 3,
      notes: 'hylla 4',
      manualOrder: true,
      orderedAt: DateTime.utc(2026, 1, 2, 9, 30),
      orderedBy: 'u1',
      updatedAt: DateTime.utc(2026, 1, 3, 8, 15),
    );

void main() {
  test('artikeln kan sparas som JSON och läsas tillbaka', () {
    final entry = TrashEntry(
      article: _article(),
      deletedAt: DateTime.utc(2026, 1, 4, 10),
    );
    final back = trashEntryFromJson(jsonEncode(trashEntryToJson(entry)));

    expect(back, isNotNull);
    expect(back!.article.id, 'a1');
    expect(back.article.name, 'Tejp 50 m');
    expect(back.article.sku, '12345');
    expect(back.article.targetQuantity, 20);
    expect(back.article.piecesPerPallet, 50);
    expect(back.article.unitPriceExVat, 12.5);
    expect(back.article.priceUnitLabel, 'st');
    expect(back.article.notes, 'hylla 4');
    expect(back.article.manualOrder, isTrue);
    expect(back.article.sortOrder, 3);
    expect(back.article.orderedBy, 'u1');
    expect(back.article.updatedAt, DateTime.utc(2026, 1, 3, 8, 15));
    expect(back.article.orderedAt, DateTime.utc(2026, 1, 2, 9, 30));
    expect(back.deletedAt, DateTime.utc(2026, 1, 4, 10));
  });

  test('metaKey pekar på artikelns nyckel', () {
    final entry = TrashEntry(
      article: _article(),
      deletedAt: DateTime.utc(2026, 1, 4, 10),
    );
    expect(entry.metaKey, trashKey('a1'));
    expect(entry.metaKey.startsWith(trashPrefix), isTrue);
  });

  test('trasig post ger null i stället för krasch', () {
    expect(trashEntryFromJson('inte json'), isNull);
    expect(trashEntryFromJson('{}'), isNull);
    expect(trashEntryFromJson('{"id":"a1"}'), isNull);
    expect(
      trashEntryFromJson(
        '{"id":"a1","deletedAt":"2026-01-04T10:00:00.000Z"}',
      ),
      isNull,
    );
  });
}
