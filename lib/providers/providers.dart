import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/article_repository.dart';
import '../data/database/database.dart';
import '../data/inventory_repository.dart';
import '../data/product_lookup/product_lookup_service.dart';
import '../domain/order_suggestion.dart';
import '../domain/supplier.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final articleRepositoryProvider = Provider<ArticleRepository>((ref) {
  return ArticleRepository(ref.watch(databaseProvider));
});

final productLookupServiceProvider = Provider<ProductLookupService>((ref) {
  final service = ProductLookupService.shared();
  ref.onDispose(service.dispose);
  return service;
});

final inventoryRepositoryProvider = Provider<InventoryRepository>((ref) {
  return InventoryRepository(ref.watch(databaseProvider));
});

final bootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(articleRepositoryProvider).seedFromAssetsIfEmpty();
});

enum SupplierFilter { all, rajapack, pacson }

extension SupplierFilterX on SupplierFilter {
  String get label => switch (this) {
        SupplierFilter.all => 'Alla',
        SupplierFilter.rajapack => 'Rajapack',
        SupplierFilter.pacson => 'Pacson',
      };

  bool matches(Supplier supplier) => switch (this) {
        SupplierFilter.all => true,
        SupplierFilter.rajapack => supplier == Supplier.rajapack,
        SupplierFilter.pacson => supplier == Supplier.pacson,
      };
}

final supplierFilterProvider = StateProvider<SupplierFilter>(
  (ref) => SupplierFilter.all,
);

final articlesProvider = StreamProvider<List<ArticleView>>((ref) {
  ref.watch(bootstrapProvider);
  return ref.watch(articleRepositoryProvider).watchArticlesWithLatestCounts();
});

final filteredArticlesProvider = Provider<AsyncValue<List<ArticleView>>>((ref) {
  final filter = ref.watch(supplierFilterProvider);
  return ref.watch(articlesProvider).whenData(
        (list) => list.where((a) => filter.matches(a.supplier)).toList(),
      );
});

final activeSessionProvider = FutureProvider<InventorySession?>((ref) {
  return ref.watch(inventoryRepositoryProvider).activeSession();
});

class OrderLineView {
  const OrderLineView({
    required this.article,
    required this.suggestion,
  });

  final ArticleView article;
  final OrderSuggestion suggestion;
}

final orderLinesProvider = Provider<AsyncValue<List<OrderLineView>>>((ref) {
  return ref.watch(articlesProvider).whenData((views) {
    final lines = <OrderLineView>[];
    for (final view in views) {
      final suggestion = suggestOrder(
        targetQuantity: view.article.targetQuantity,
        countedQuantity: view.lastCountedQuantity,
        manualOrder: view.article.manualOrder,
      );
      if (suggestion != null) {
        lines.add(OrderLineView(article: view, suggestion: suggestion));
      }
    }
    return lines;
  });
});
