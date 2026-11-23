import 'package:bau_emb/app.dart';
import 'package:bau_emb/data/article_repository.dart';
import 'package:bau_emb/data/database/database.dart';
import 'package:bau_emb/providers/providers.dart';
import 'package:bau_emb/strings_sv.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app visar titel', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          bootstrapProvider.overrideWith((ref) async {}),
          articlesProvider.overrideWith(
            (ref) => Stream<List<ArticleView>>.value(const []),
          ),
          activeSessionProvider.overrideWith(
            (ref) => Stream<InventorySession?>.value(null),
          ),
          activeSessionCountsProvider.overrideWith(
            (ref) => Stream<Map<String, double>>.value(const {}),
          ),
          orderLinesProvider.overrideWith(
            (ref) => const AsyncData<List<OrderLineView>>([]),
          ),
        ],
        child: const BauEmbApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(StringsSv.appTitle), findsOneWidget);
    expect(find.text(StringsSv.tabArticles), findsOneWidget);

    // Drift schemalägger en timer när strömmarna stängs. Montera av trädet och
    // stäng databasen inne i testet, annars klagar flutter_test på en
    // kvarglömd timer när testet tar slut.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(db.close);
    await tester.pump();
  });
}
