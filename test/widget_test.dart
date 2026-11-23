import 'package:bau_emb/app.dart';
import 'package:bau_emb/data/article_repository.dart';
import 'package:bau_emb/data/database/database.dart';
import 'package:bau_emb/domain/restock_forecast.dart';
import 'package:bau_emb/domain/supplier.dart';
import 'package:bau_emb/domain/sync_status.dart';
import 'package:bau_emb/providers/providers.dart';
import 'package:bau_emb/strings_sv.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app visar titel', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    // Telefonstorlek: appen är byggd för mobil, standardfönstret 800x600 ger
    // layout som aldrig händer på en telefon.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(db.close);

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
          // Allt som läser syncMeta via drift ersätts: annars öppnar testet en
          // riktig databasström och drift lämnar en timer i fejktiden.
          syncStatusProvider.overrideWith(
            (ref) => Stream<SyncStatus>.value(
              SyncStatus.fromMeta(const <String, String>{}),
            ),
          ),
          leadTimesProvider.overrideWith(
            (ref) => Stream<Map<Supplier, LeadTime>>.value(defaultLeadTimes),
          ),
        ],
        child: const BauEmbApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(StringsSv.appTitle), findsOneWidget);
    expect(find.text(StringsSv.tabArticles), findsOneWidget);

    // Montera av trädet medan testet kör, så inget ligger kvar och tickar när
    // flutter_test kontrollerar att inga timers väntar.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
