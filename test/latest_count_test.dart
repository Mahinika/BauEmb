import 'package:bau_emb/data/database/database.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('latestCountedQuantitiesByArticle skips empty completed session', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await db.into(db.articles).insert(
          ArticlesCompanion.insert(
            id: 'a1',
            supplier: 'rajapack',
            sku: '1',
            name: 'Låda',
            unit: 'piece',
            targetQuantity: 100,
          ),
        );

    final oldSession = DateTime(2026, 1, 1);
    final newEmpty = DateTime(2026, 2, 1);

    await db.into(db.inventorySessions).insert(
          InventorySessionsCompanion.insert(
            id: 's-old',
            startedAt: oldSession,
            completedAt: Value(oldSession.add(const Duration(hours: 1))),
          ),
        );
    await db.into(db.inventoryLines).insert(
          InventoryLinesCompanion.insert(
            sessionId: 's-old',
            articleId: 'a1',
            countedQuantity: 2222,
          ),
        );

    await db.into(db.inventorySessions).insert(
          InventorySessionsCompanion.insert(
            id: 's-empty',
            startedAt: newEmpty,
            completedAt: Value(newEmpty.add(const Duration(hours: 1))),
          ),
        );

    final counts = await db.latestCountedQuantitiesByArticle();
    expect(counts['a1'], 2222);
  });
}
