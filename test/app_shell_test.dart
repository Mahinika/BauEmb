import 'package:bau_emb/data/article_repository.dart';
import 'package:bau_emb/data/database/database.dart';
import 'package:bau_emb/domain/restock_forecast.dart';
import 'package:bau_emb/domain/supplier.dart';
import 'package:bau_emb/domain/sync_status.dart';
import 'package:bau_emb/features/shell/app_shell.dart';
import 'package:bau_emb/providers/providers.dart';
import 'package:bau_emb/strings_sv.dart';
import 'package:bau_emb/theme/bauhaus_widgets.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AppShell visar titel och flikar', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    // Telefonstorlek: appen är byggd för mobil, standardfönstret 800x600 ger
    // layout som aldrig händer på en telefon.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: _shellOverrides(db),
        child: const MaterialApp(home: AppShell()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsSv.appTitle), findsOneWidget);
    expect(find.text(StringsSv.tabArticles), findsOneWidget);
    expect(find.text(StringsSv.tabInventory), findsOneWidget);
    expect(find.text(StringsSv.tabOrder), findsOneWidget);
    expect(find.text(StringsSv.tabBoxFinder), findsOneWidget);
    // Montera av trädet i testet: drift schemalägger en timer när strömmarna
    // stängs, och den måste hinna köras innan testet tar slut.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('inventeringsflik visar start innan session', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    // Telefonstorlek: appen är byggd för mobil, standardfönstret 800x600 ger
    // layout som aldrig händer på en telefon.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: _shellOverrides(db),
        child: const MaterialApp(home: AppShell()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsSv.finishInventory), findsNothing);

    await tester.tap(find.text(StringsSv.tabInventory));
    await tester.pumpAndSettle();

    expect(find.text(StringsSv.startInventory), findsOneWidget);
    expect(find.text(StringsSv.finishInventory), findsNothing);

    await tester.tap(find.text(StringsSv.startInventory));
    await tester.pumpAndSettle();

    expect(find.text(StringsSv.finishInventory), findsOneWidget);
    // Montera av trädet i testet: drift schemalägger en timer när strömmarna
    // stängs, och den måste hinna köras innan testet tar slut.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('flikbyte till beställ', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    // Telefonstorlek: appen är byggd för mobil, standardfönstret 800x600 ger
    // layout som aldrig händer på en telefon.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: _shellOverrides(db),
        child: const MaterialApp(home: AppShell()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsSv.tabOrder));
    await tester.pumpAndSettle();

    expect(find.text(StringsSv.toOrder), findsOneWidget);
    expect(find.text(StringsSv.nothingToOrder), findsOneWidget);
    // Montera av trädet i testet: drift schemalägger en timer när strömmarna
    // stängs, och den måste hinna köras innan testet tar slut.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('BauhausEmptyState renderar titel', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BauhausEmptyState(
            icon: Icons.inbox,
            title: 'Testtitel',
            message: 'Testmeddelande',
          ),
        ),
      ),
    );

    expect(find.text('Testtitel'), findsOneWidget);
    expect(find.text('Testmeddelande'), findsOneWidget);
  });
}

List<Override> _shellOverrides(AppDatabase db) {
  return [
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
    // Allt som läser syncMeta via drift ersätts: annars lämnar drift en timer i
    // fejktiden och flutter_test klagar ("A Timer is still pending").
    syncStatusProvider.overrideWith(
      (ref) => Stream<SyncStatus>.value(
        SyncStatus.fromMeta(const <String, String>{}),
      ),
    ),
    leadTimesProvider.overrideWith(
      (ref) => Stream<Map<Supplier, LeadTime>>.value(defaultLeadTimes),
    ),
  ];
}
