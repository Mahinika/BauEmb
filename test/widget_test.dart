import 'package:bau_emb/app.dart';
import 'package:bau_emb/data/article_repository.dart';
import 'package:bau_emb/data/database/database.dart';
import 'package:bau_emb/providers/providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app visar titel', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          bootstrapProvider.overrideWith((ref) async {}),
          articlesProvider.overrideWith(
            (ref) => Stream<List<ArticleView>>.value(const []),
          ),
          activeSessionProvider.overrideWith((ref) => Future.value(null)),
        ],
        child: const BauEmbApp(),
      ),
    );
    await tester.pump();
    expect(find.text('Packinventering'), findsOneWidget);
  });
}
