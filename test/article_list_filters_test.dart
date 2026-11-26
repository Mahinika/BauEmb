import 'package:bau_emb/data/article_repository.dart';
import 'package:bau_emb/data/database/database.dart';
import 'package:bau_emb/providers/providers.dart';
import 'package:flutter_test/flutter_test.dart';

ArticleView _view({
  required String id,
  required String name,
  required String sku,
  String supplier = 'rajapack',
  double target = 10,
  bool manualOrder = false,
  String? notes,
  double? lastCountedQuantity,
}) {
  return ArticleView(
    lastCountedQuantity: lastCountedQuantity,
    article: Article(
      id: id,
      supplier: supplier,
      sku: sku,
      name: name,
      productUrl: null,
      unit: 'piece',
      piecesPerPallet: null,
      targetQuantity: target,
      sortOrder: 0,
      notes: notes,
      manualOrder: manualOrder,
      updatedAt: DateTime(2024),
    ),
  );
}

void main() {
  test('filterArticleList söker namn och sku', () {
    final list = [
      _view(id: '1', name: 'Kartong A', sku: 'K100'),
      _view(id: '2', name: 'Pall B', sku: 'P200'),
    ];
    final filtered = filterArticleList(
      list,
      supplierFilter: SupplierFilter.all,
      searchQuery: 'pall',
      onlyToOrder: false,
    );
    expect(filtered.length, 1);
    expect(filtered.single.article.sku, 'P200');
  });

  test('filterArticleList visar bara artiklar under mål', () {
    final list = [
      _view(id: '1', name: 'A', sku: '1', target: 10, lastCountedQuantity: 4),
      _view(id: '2', name: 'B', sku: '2', target: 10, lastCountedQuantity: 10),
      _view(id: '3', name: 'C', sku: '3', target: 10, lastCountedQuantity: 12),
      _view(id: '4', name: 'D', sku: '4', target: 10),
    ];

    final filtered = filterArticleList(
      list,
      supplierFilter: SupplierFilter.all,
      searchQuery: '',
      onlyToOrder: false,
      onlyBelowTarget: true,
    );

    expect(filtered.map((v) => v.article.id), ['1']);
  });

  test('filterArticleList använder pågående session när den finns', () {
    final list = [
      // Senaste avslutade räkningen är över mål ...
      _view(id: '1', name: 'A', sku: '1', target: 10, lastCountedQuantity: 12),
      // ... men i den pågående sessionen är den under.
      _view(id: '2', name: 'B', sku: '2', target: 10, lastCountedQuantity: 12),
    ];

    final filtered = filterArticleList(
      list,
      supplierFilter: SupplierFilter.all,
      searchQuery: '',
      onlyToOrder: false,
      onlyBelowTarget: true,
      sessionCounts: const <String, double>{'2': 3},
    );

    expect(filtered.map((v) => v.article.id), ['2']);
  });

  test('filterArticleList kan visa bara artiklar som ska beställas nu', () {
    final list = [
      _view(id: '1', name: 'Kartong A', sku: 'K100'),
      _view(id: '2', name: 'Pall B', sku: 'P200'),
      _view(id: '3', name: 'Tejp C', sku: 'T300'),
    ];
    final filtered = filterArticleList(
      list,
      supplierFilter: SupplierFilter.all,
      searchQuery: '',
      onlyToOrder: false,
      onlyOrderNow: true,
      orderNowIds: const {'2'},
    );
    expect(filtered.map((v) => v.article.id), ['2']);
  });

  test('utan prognos ännu filtreras inget bort', () {
    final list = [
      _view(id: '1', name: 'Kartong A', sku: 'K100'),
      _view(id: '2', name: 'Pall B', sku: 'P200'),
    ];
    final filtered = filterArticleList(
      list,
      supplierFilter: SupplierFilter.all,
      searchQuery: '',
      onlyToOrder: false,
      onlyOrderNow: true,
      orderNowIds: null,
    );
    expect(filtered.length, 2);
  });

  test('firstUncountedArticleId hittar första oräknade', () {
    final list = [
      _view(id: '1', name: 'A', sku: '1'),
      _view(id: '2', name: 'B', sku: '2'),
      _view(id: '3', name: 'C', sku: '3'),
    ];

    expect(firstUncountedArticleId(list, const <String, double>{'1': 4}), '2');
    expect(
      firstUncountedArticleId(list, const <String, double>{'1': 4, '2': 0}),
      '3',
    );
    expect(
      firstUncountedArticleId(
        list,
        const <String, double>{'1': 4, '2': 5, '3': 6},
      ),
      isNull,
    );
  });

  test('articleListFiltersActive när sök är ifyllt', () {
    expect(
      articleListFiltersActive(
        searchQuery: 'x',
        supplierFilter: SupplierFilter.all,
        onlyToOrder: false,
      ),
      isTrue,
    );
    expect(
      articleListFiltersActive(
        searchQuery: '',
        supplierFilter: SupplierFilter.all,
        onlyToOrder: false,
      ),
      isFalse,
    );
  });

  test('filterArticleList hittar hyllplatsen i anteckningen', () {
    final list = [
      _view(id: '1', name: 'Kartong A', sku: 'K100', notes: 'Hylla 4'),
      _view(id: '2', name: 'Pall B', sku: 'P200', notes: 'Hylla 9'),
    ];

    final filtered = filterArticleList(
      list,
      supplierFilter: SupplierFilter.all,
      searchQuery: 'h4',
      onlyToOrder: false,
    );

    expect(filtered.single.article.id, '1');
  });

  test('filterArticleList sorterar med minst kvar först', () {
    final list = [
      _view(id: '1', name: 'A', sku: '1', lastCountedQuantity: 40),
      _view(id: '2', name: 'B', sku: '2', lastCountedQuantity: 2),
      _view(id: '3', name: 'C', sku: '3'),
      _view(id: '4', name: 'D', sku: '4', lastCountedQuantity: 10),
    ];

    final filtered = filterArticleList(
      list,
      supplierFilter: SupplierFilter.all,
      searchQuery: '',
      onlyToOrder: false,
      lowestCountedFirst: true,
    );

    // Aldrig räknade artiklar hamnar sist.
    expect(filtered.map((v) => v.article.id).toList(), ['2', '4', '1', '3']);
  });

  test('filterArticleList visar bara artiklar som borde inventeras', () {
    final list = [
      _view(id: '1', name: 'Kartong A', sku: 'K100'),
      _view(id: '2', name: 'Pall B', sku: 'P200'),
    ];

    final filtered = filterArticleList(
      list,
      supplierFilter: SupplierFilter.all,
      searchQuery: '',
      onlyToOrder: false,
      onlyCountSoon: true,
      countSoonIds: {'2'},
    );

    expect(filtered.map((v) => v.article.id).toList(), ['2']);
  });

  test('filterArticleList sorterar i hyllordning när den är på', () {
    final list = [
      _view(id: '1', name: 'B', sku: 'K1', notes: 'H10'),
      _view(id: '2', name: 'A', sku: 'K2', notes: 'H2'),
      _view(id: '3', name: 'C', sku: 'K3'),
    ];

    final filtered = filterArticleList(
      list,
      supplierFilter: SupplierFilter.all,
      searchQuery: '',
      onlyToOrder: false,
      shelfOrder: true,
    );

    expect(filtered.map((v) => v.article.id).toList(), ['2', '1', '3']);
  });

  test('articleListFiltersActive räknar de nya filtren', () {
    bool active({
      bool onlyOrderNow = false,
      bool onlyCountSoon = false,
      bool lowestCountedFirst = false,
    }) =>
        articleListFiltersActive(
          searchQuery: '',
          supplierFilter: SupplierFilter.all,
          onlyToOrder: false,
          onlyOrderNow: onlyOrderNow,
          onlyCountSoon: onlyCountSoon,
          lowestCountedFirst: lowestCountedFirst,
        );

    expect(active(), isFalse);
    expect(active(onlyOrderNow: true), isTrue);
    expect(active(onlyCountSoon: true), isTrue);
    expect(active(lowestCountedFirst: true), isTrue);
  });
}
