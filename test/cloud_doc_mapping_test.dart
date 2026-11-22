import 'package:bau_emb/data/database/database.dart';
import 'package:bau_emb/data/sync/cloud_doc_mapping.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

/// Firestore hands back `Timestamp`, the app writes `DateTime`; the mapping
/// must survive both. This mirrors what the SDK does on the wire.
Map<String, dynamic> asFirestore(Map<String, Object?> map) {
  return {
    for (final entry in map.entries)
      entry.key: entry.value is DateTime
          ? Timestamp.fromDate(entry.value! as DateTime)
          : entry.value,
  };
}

Article sampleArticle() => Article(
      id: 'a1',
      supplier: 'rajapack',
      sku: 'SKU1',
      name: 'Kartong',
      productUrl: 'https://example.com/p',
      unit: 'pallet',
      piecesPerPallet: 240,
      unitPriceExVat: 12.5,
      priceUnitLabel: '/st',
      targetQuantity: 2,
      sortOrder: 10,
      notes: 'hylla A',
      manualOrder: true,
      orderedAt: DateTime.utc(2026, 1, 2),
      orderedBy: 'uid-1',
      updatedAt: DateTime.utc(2026, 1, 3, 4, 5),
    );

void main() {
  group('article mapping', () {
    test('round trips every field', () {
      final restored = articleFromMap(
        'a1',
        asFirestore(articleToMap(sampleArticle())),
      );

      expect(restored, isNotNull);
      expect(restored!.id, 'a1');
      expect(restored.supplier, 'rajapack');
      expect(restored.sku, 'SKU1');
      expect(restored.name, 'Kartong');
      expect(restored.productUrl, 'https://example.com/p');
      expect(restored.unit, 'pallet');
      expect(restored.piecesPerPallet, 240);
      expect(restored.unitPriceExVat, 12.5);
      expect(restored.priceUnitLabel, '/st');
      expect(restored.targetQuantity, 2);
      expect(restored.sortOrder, 10);
      expect(restored.notes, 'hylla A');
      expect(restored.manualOrder, isTrue);
      expect(restored.orderedAt, DateTime.utc(2026, 1, 2));
      expect(restored.orderedBy, 'uid-1');
      expect(restored.updatedAt, DateTime.utc(2026, 1, 3, 4, 5));
    });

    test('writes exactly the keys firestore.rules allows', () {
      // Guards against adding a column without updating isValidArticle: an
      // unknown field makes the whole document fail validation server-side.
      expect(
        articleToMap(sampleArticle()).keys.toSet(),
        {
          'supplier',
          'sku',
          'name',
          'productUrl',
          'unit',
          'piecesPerPallet',
          'unitPriceExVat',
          'priceUnitLabel',
          'targetQuantity',
          'sortOrder',
          'notes',
          'manualOrder',
          'orderedAt',
          'orderedBy',
          'updatedAt',
        },
      );
    });

    test('round trips nulls', () {
      final article = sampleArticle();
      final sparse = Article(
        id: article.id,
        supplier: article.supplier,
        sku: article.sku,
        name: article.name,
        unit: 'piece',
        targetQuantity: 1,
        sortOrder: 0,
        manualOrder: false,
        updatedAt: article.updatedAt,
      );
      final restored = articleFromMap(
        'a1',
        asFirestore(articleToMap(sparse)),
      );
      expect(restored, isNotNull);
      expect(restored!.productUrl, isNull);
      expect(restored.piecesPerPallet, isNull);
      expect(restored.unitPriceExVat, isNull);
      expect(restored.orderedAt, isNull);
      expect(restored.manualOrder, isFalse);
    });

    test('drops documents without a readable updatedAt', () {
      final map = asFirestore(articleToMap(sampleArticle()))
        ..remove('updatedAt');
      expect(articleFromMap('a1', map), isNull);
    });
  });

  group('session mapping', () {
    test('round trips', () {
      final session = InventorySession(
        id: 's1',
        startedAt: DateTime.utc(2026, 2, 1),
        completedAt: DateTime.utc(2026, 2, 2),
        note: 'vår',
        startedBy: 'uid-1',
        completedBy: 'uid-2',
        updatedAt: DateTime.utc(2026, 2, 2),
      );
      final restored = sessionFromMap(
        's1',
        asFirestore(sessionToMap(session)),
      );
      expect(restored, isNotNull);
      expect(restored!.startedAt, session.startedAt);
      expect(restored.completedAt, session.completedAt);
      expect(restored.note, 'vår');
      expect(restored.completedBy, 'uid-2');
    });
  });

  group('line mapping', () {
    test('document id must match session + article', () {
      final line = InventoryLine(
        sessionId: 's1',
        articleId: 'a1',
        countedQuantity: 7,
        countedBy: 'uid-1',
        updatedAt: DateTime.utc(2026, 2, 3),
      );
      final map = asFirestore(lineToMap(line));

      expect(lineDocId(line), 's1_a1');
      expect(lineFromMap('s1_a1', map), isNotNull);
      expect(lineFromMap('s1_a1', map)!.countedQuantity, 7);
      // A document stored under the wrong id is ignored instead of being
      // trusted (the rules enforce the same pairing on write).
      expect(lineFromMap('other', map), isNull);
    });

    test('drops documents without a numeric count', () {
      expect(
        lineFromMap('s1_a1', {
          'sessionId': 's1',
          'articleId': 'a1',
          'updatedAt': Timestamp.fromDate(DateTime.utc(2026, 2, 3)),
        }),
        isNull,
      );
    });
  });
}
