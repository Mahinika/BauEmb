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
}) {
  return ArticleView(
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
      notes: null,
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
}
