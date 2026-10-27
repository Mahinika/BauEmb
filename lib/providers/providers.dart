import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_update/app_update_service.dart';
import '../data/article_repository.dart';
import '../data/auth/auth_repository.dart';
import '../data/database/database.dart';
import '../data/inventory_repository.dart';
import '../data/product_lookup/box_finder_service.dart';
import '../data/product_lookup/product_lookup_service.dart';
import '../data/sync/cloud_sync.dart';
import '../domain/order_suggestion.dart';
import '../domain/supplier.dart';
import '../strings_sv.dart';

/// Tests leave this false so the widget tree never talks to Firebase.
final authRequiredProvider = Provider<bool>((ref) => false);

final appUpdateServiceProvider = Provider<AppUpdateService>((ref) {
  final service = AppUpdateService();
  ref.onDispose(service.dispose);
  return service;
});

final syncNoticeProvider = Provider<ValueNotifier<String?>>((ref) {
  final notice = ValueNotifier<String?>(null);
  ref.onDispose(notice.dispose);
  return notice;
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return FirebaseAuthRepository();
});

final authUserProvider = StreamProvider<AppUser?>((ref) {
  if (!ref.watch(authRequiredProvider)) {
    return Stream<AppUser?>.value(null);
  }
  return ref.watch(authRepositoryProvider).watchUser();
});

final cloudSyncProvider = Provider<CloudSync?>((ref) {
  if (!ref.watch(authRequiredProvider)) return null;
  final user = ref.watch(authUserProvider).asData?.value;
  if (user == null) return null;
  return CloudSync(
    uid: user.uid,
    firestore: FirebaseFirestore.instanceFor(
      app: Firebase.app(),
      databaseId: firestoreDatabaseId,
    ),
    notice: ref.watch(syncNoticeProvider),
  );
});

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final articleRepositoryProvider = Provider<ArticleRepository>((ref) {
  return ArticleRepository(
    ref.watch(databaseProvider),
    cloud: ref.watch(cloudSyncProvider),
    lookup: ref.watch(productLookupServiceProvider),
  );
});

final productLookupServiceProvider = Provider<ProductLookupService>((ref) {
  final service = ProductLookupService.shared();
  ref.onDispose(service.dispose);
  return service;
});

final boxFinderServiceProvider = Provider<BoxFinderService>((ref) {
  final service = BoxFinderService.shared();
  ref.onDispose(service.dispose);
  return service;
});

final inventoryRepositoryProvider = Provider<InventoryRepository>((ref) {
  return InventoryRepository(
    ref.watch(databaseProvider),
    cloud: ref.watch(cloudSyncProvider),
  );
});

final bootstrapProvider = FutureProvider<void>((ref) async {
  final repo = ref.watch(articleRepositoryProvider);
  final cloud = ref.watch(cloudSyncProvider);
  if (cloud == null) {
    await repo.seedFromAssetsIfEmpty();
    return;
  }
  final result = await cloud.pullAndMerge(ref.watch(databaseProvider));
  if (result.remoteWasEmpty) {
    await repo.seedFromAssetsIfEmpty();
  }
});

enum SupplierFilter { all, rajapack, pacson }

extension SupplierFilterX on SupplierFilter {
  String get label => switch (this) {
        SupplierFilter.all => StringsSv.filterAll,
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

final homeSearchQueryProvider = StateProvider<String>((ref) => '');

final inventorySearchQueryProvider = StateProvider<String>((ref) => '');

final onlyToOrderFilterProvider = StateProvider<bool>((ref) => false);

/// Aktiv flik i [AppShell]: 0 artiklar, 1 inventera, 2 beställ, 3 lådor.
final shellTabProvider = StateProvider<int>((ref) => 0);

void clearArticleListFilters(WidgetRef ref) {
  ref.read(homeSearchQueryProvider.notifier).state = '';
  ref.read(inventorySearchQueryProvider.notifier).state = '';
  ref.read(supplierFilterProvider.notifier).state = SupplierFilter.all;
  ref.read(onlyToOrderFilterProvider.notifier).state = false;
}

List<ArticleView> filterArticleList(
  List<ArticleView> list, {
  required SupplierFilter supplierFilter,
  required String searchQuery,
  required bool onlyToOrder,
}) {
  final query = searchQuery.trim().toLowerCase();
  var result = list.where((a) => supplierFilter.matches(a.supplier));
  if (query.isNotEmpty) {
    result = result.where((a) {
      final name = a.article.name.toLowerCase();
      final sku = a.article.sku.toLowerCase();
      return name.contains(query) || sku.contains(query);
    });
  }
  if (onlyToOrder) {
    result = result.where((a) {
      final suggestion = suggestOrder(
        targetQuantity: a.article.targetQuantity,
        countedQuantity: a.lastCountedQuantity,
        manualOrder: a.article.manualOrder,
      );
      return suggestion != null;
    });
  }
  return result.toList();
}

bool articleListFiltersActive({
  required String searchQuery,
  required SupplierFilter supplierFilter,
  required bool onlyToOrder,
}) {
  return searchQuery.trim().isNotEmpty ||
      supplierFilter != SupplierFilter.all ||
      onlyToOrder;
}

final articlesProvider = StreamProvider<List<ArticleView>>((ref) {
  ref.watch(bootstrapProvider);
  return ref.watch(articleRepositoryProvider).watchArticlesWithLatestCounts();
});

final homeFilteredArticlesProvider = Provider<AsyncValue<List<ArticleView>>>((ref) {
  final filter = ref.watch(supplierFilterProvider);
  final query = ref.watch(homeSearchQueryProvider);
  final onlyToOrder = ref.watch(onlyToOrderFilterProvider);
  return ref.watch(articlesProvider).whenData(
        (list) => filterArticleList(
          list,
          supplierFilter: filter,
          searchQuery: query,
          onlyToOrder: onlyToOrder,
        ),
      );
});

final inventoryFilteredArticlesProvider =
    Provider<AsyncValue<List<ArticleView>>>((ref) {
  final query = ref.watch(inventorySearchQueryProvider);
  return ref.watch(articlesProvider).whenData(
        (list) => filterArticleList(
          list,
          supplierFilter: SupplierFilter.all,
          searchQuery: query,
          onlyToOrder: false,
        ),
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
