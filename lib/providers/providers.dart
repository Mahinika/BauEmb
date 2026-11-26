import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_update/app_update_service.dart';
import '../data/article_repository.dart';
import '../data/auth/auth_repository.dart';
import '../data/database/database.dart';
import '../data/inventory_repository.dart';
import '../data/lead_time_store.dart';
import '../data/product_lookup/box_finder_service.dart';
import '../data/product_lookup/product_lookup_service.dart';
import '../data/team/team_repository.dart';
import '../data/sync/cloud_sync.dart';
import '../data/ui_prefs_store.dart';
import '../data/trash/line_trash_store.dart';
import '../data/trash/trash_store.dart';
import '../domain/article_search.dart';
import '../domain/count_priority.dart';
import '../domain/consumption.dart';
import '../domain/order_suggestion.dart';
import '../domain/restock_forecast.dart';
import '../domain/shelf_order.dart';
import '../domain/supplier.dart';
import '../domain/sync_status.dart';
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

final trashStoreProvider = Provider<TrashStore>((ref) {
  return TrashStore(ref.watch(databaseProvider));
});

/// Papperskorgens innehåll, nyast raderad först.
final trashProvider = FutureProvider.autoDispose<List<TrashEntry>>((ref) {
  return ref.watch(trashStoreProvider).list();
});

final lineTrashStoreProvider = Provider<LineTrashStore>((ref) {
  return LineTrashStore(ref.watch(databaseProvider));
});

/// Borttagna räkningar, nyast först.
final lineTrashProvider = FutureProvider.autoDispose<List<TrashedLine>>((ref) {
  return ref.watch(lineTrashStoreProvider).list();
});

/// Lever med `syncMeta`: uppdateras när en synk går igenom eller en radering
/// hamnar i kön. Grunden för den ärliga statusraden på startsidan.
final syncStatusProvider = StreamProvider<SyncStatus>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.syncMeta).watch().map(
        (rows) => SyncStatus.fromMeta({
          for (final row in rows) row.key: row.value,
        }),
      );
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

final teamRepositoryProvider = Provider<TeamRepository>((ref) {
  return TeamRepository(
    FirebaseFirestore.instanceFor(
      app: Firebase.app(),
      databaseId: firestoreDatabaseId,
    ),
  );
});

final teamIdProvider = StreamProvider<String?>((ref) {
  if (!ref.watch(authRequiredProvider)) {
    return Stream<String?>.value(null);
  }
  final user = ref.watch(authUserProvider).asData?.value;
  if (user == null) return Stream<String?>.value(null);
  return ref.watch(teamRepositoryProvider).watchTeamId(user.uid);
});

final teamBootstrapProvider = FutureProvider<String?>((ref) async {
  if (!ref.watch(authRequiredProvider)) return null;
  final user = ref.watch(authUserProvider).asData?.value;
  if (user == null) return null;
  final repo = ref.watch(teamRepositoryProvider);
  final displayName = user.email?.split('@').first ?? 'Användare';
  var teamId = await repo.readTeamId(user.uid);
  if (teamId != null) {
    // `restoreOwnMembership` returnerar true även när raden redan finns, och
    // lagar annars en saknad medlemsrad åt lagrets ägare.
    final isMember = await repo.restoreOwnMembership(
      uid: user.uid,
      displayName: displayName,
      teamId: teamId,
    );
    if (isMember) {
      await repo.finishLegacyMigrationIfNeeded(uid: user.uid, teamId: teamId);
      return teamId;
    }
    teamId = null;
  }
  teamId = await repo.migrateLegacyPersonalData(
    uid: user.uid,
    displayName: displayName,
    teamName: StringsSv.defaultTeamName,
  );
  return teamId;
});

final currentTeamProvider = FutureProvider<TeamInfo?>((ref) async {
  final teamId = await ref.watch(teamBootstrapProvider.future);
  if (teamId == null) return null;
  return ref.watch(teamRepositoryProvider).readTeam(teamId);
});

final teamMembersProvider = FutureProvider<List<TeamMember>>((ref) async {
  final teamId = await ref.watch(teamBootstrapProvider.future);
  if (teamId == null) return const [];
  return ref.watch(teamRepositoryProvider).listMembers(teamId);
});

class TeamActions {
  TeamActions(this._ref);

  final Ref _ref;

  Future<void> createTeamForCurrentUser({required String teamName}) async {
    final user = _ref.read(authUserProvider).asData?.value;
    if (user == null) throw StateError(StringsSv.authRequiredForTeam);
    await _ref.read(teamRepositoryProvider).createTeam(
          uid: user.uid,
          displayName: user.email?.split('@').first ?? 'Användare',
          teamName: teamName,
        );
  }

  Future<void> joinTeamForCurrentUser({required String joinCode}) async {
    final user = _ref.read(authUserProvider).asData?.value;
    if (user == null) throw StateError(StringsSv.authRequiredForTeam);
    await _ref.read(teamRepositoryProvider).joinTeam(
          uid: user.uid,
          displayName: user.email?.split('@').first ?? 'Användare',
          joinCode: joinCode,
        );
  }

  Future<void> rotateJoinCodeForCurrentUser() async {
    final user = _ref.read(authUserProvider).asData?.value;
    final teamId = await _ref.read(teamBootstrapProvider.future);
    if (user == null || teamId == null) {
      throw StateError(StringsSv.authRequiredForTeam);
    }
    await _ref.read(teamRepositoryProvider).rotateJoinCode(
          teamId: teamId,
          ownerUid: user.uid,
        );
  }

  Future<void> removeMemberForCurrentUser({required String memberUid}) async {
    final user = _ref.read(authUserProvider).asData?.value;
    final teamId = await _ref.read(teamBootstrapProvider.future);
    if (user == null || teamId == null) {
      throw StateError(StringsSv.authRequiredForTeam);
    }
    await _ref.read(teamRepositoryProvider).removeMember(
          teamId: teamId,
          ownerUid: user.uid,
          memberUid: memberUid,
        );
  }
}

final teamActionsProvider = Provider<TeamActions>((ref) => TeamActions(ref));

final cloudSyncProvider = Provider<CloudSync?>((ref) {
  if (!ref.watch(authRequiredProvider)) return null;
  final user = ref.watch(authUserProvider).asData?.value;
  final teamId = ref.watch(teamBootstrapProvider).asData?.value;
  if (user == null || teamId == null) return null;
  return CloudSync(
    teamId: teamId,
    uid: user.uid,
    firestore: FirebaseFirestore.instanceFor(
      app: Firebase.app(),
      databaseId: firestoreDatabaseId,
    ),
    notice: ref.watch(syncNoticeProvider),
    localDb: ref.watch(databaseProvider),
  );
});

final realtimeSyncProvider = Provider<void>((ref) {
  final cloud = ref.watch(cloudSyncProvider);
  final db = ref.watch(databaseProvider);
  if (cloud == null) return;
  cloud.startRealtimeSync(db);
  ref.onDispose(cloud.stopRealtimeSync);
});

/// One-shot pull behind "Synka nu".
///
/// Callers must `ref.invalidate(manualSyncProvider)` before reading `.future`:
/// this provider is not `autoDispose`, so a second read would otherwise hand
/// back the cached, already-completed future and report success without
/// touching the network. [bootstrapProvider] is deliberately not invalidated
/// here — it calls `pullAndMerge` itself, and the drift streams already refresh
/// the UI after the merge.
final manualSyncProvider = FutureProvider<void>((ref) async {
  final cloud = ref.read(cloudSyncProvider);
  if (cloud == null) return;
  await cloud.pullAndMerge(ref.read(databaseProvider));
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
  final user = ref.watch(authUserProvider).asData?.value;
  return InventoryRepository(
    ref.watch(databaseProvider),
    cloud: ref.watch(cloudSyncProvider),
    actorUid: user?.uid,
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

/// Nollställer allt som kan dölja artiklar – sökning, leverantör, "att
/// beställa", "beställ nu" och sorteringen – så listan blir komplett igen.
void clearArticleListFilters(WidgetRef ref) {
  ref.read(homeSearchQueryProvider.notifier).state = '';
  ref.read(inventorySearchQueryProvider.notifier).state = '';
  ref.read(supplierFilterProvider.notifier).state = SupplierFilter.all;
  ref.read(onlyToOrderFilterProvider.notifier).state = false;
  ref.read(onlyOrderNowFilterProvider.notifier).state = false;
  ref.read(onlyCountSoonFilterProvider.notifier).state = false;
  ref.read(shelfOrderProvider.notifier).state = false;
  ref.read(lowestCountedFirstProvider.notifier).state = false;
}

final onlyUncountedFilterProvider = StateProvider<bool>((ref) => false);

/// Visar artiklar där den aktuella räkningen är under mål, så att avvikelserna
/// kan gås igenom utan att scrolla hela listan.
final onlyBelowTargetFilterProvider = StateProvider<bool>((ref) => false);

/// Visar bara artiklar som behöver beställas nu enligt förbrukningsprognosen.
final onlyOrderNowFilterProvider = StateProvider<bool>((ref) => false);

/// Visar bara artiklar som borde inventeras snart (lagret tar slut inom
/// [countSoonDays] dagar).
final onlyCountSoonFilterProvider = StateProvider<bool>((ref) => false);

/// Sorterar listan i hyllordning (H2 före H10) i stället för bokstavsordning.
final shelfOrderProvider = StateProvider<bool>((ref) => false);

/// Sorterar listan med minst kvar först i stället för hyllordning.
final lowestCountedFirstProvider = StateProvider<bool>((ref) => false);

final uiPrefsStoreProvider = Provider<UiPrefsStore>((ref) {
  return UiPrefsStore(ref.watch(databaseProvider));
});

/// Kort eller kalkylark. `null` = inget val gjort i den här sessionen, då
/// används det sparade valet och annars skärmens bredd. Valet gäller
/// artikellistan, inventeringen och beställningslistan.
final cardViewProvider = StateProvider<bool?>((ref) => null);

/// Sparat vyval från `syncMeta`, så valet håller mellan starter.
final savedCardViewProvider = StreamProvider<bool?>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.syncMeta).watch().map((rows) {
    for (final row in rows) {
      if (row.key == UiPrefsStore.cardViewKey) return row.value == '1';
    }
    return null;
  });
});

/// Sant när listan ska visas som kort.
///
/// Telefoner får kort även om användaren inte valt något, eftersom tabellen
/// kräver scroll i sidled.
bool prefersCards(WidgetRef ref, double width) {
  final selected = ref.watch(cardViewProvider);
  if (selected != null) return selected;
  final saved = ref.watch(savedCardViewProvider).asData?.value;
  if (saved != null) return saved;
  return width < 720;
}

/// Växlar vy och kommer ihåg valet till nästa gång.
void toggleCardView(WidgetRef ref, bool current) {
  final next = !current;
  ref.read(cardViewProvider.notifier).state = next;
  unawaited(ref.read(uiPrefsStoreProvider).saveCardView(cards: next));
}

List<ArticleView> filterArticleList(
  List<ArticleView> list, {
  required SupplierFilter supplierFilter,
  required String searchQuery,
  required bool onlyToOrder,
  bool onlyUncounted = false,
  bool onlyBelowTarget = false,
  bool onlyOrderNow = false,
  bool onlyCountSoon = false,
  bool lowestCountedFirst = false,
  bool shelfOrder = false,
  Map<String, double>? sessionCounts,
  Set<String>? orderNowIds,
  Set<String>? countSoonIds,
}) {
  final query = searchQuery.trim();
  var result = list.where((a) => supplierFilter.matches(a.supplier));
  if (query.isNotEmpty) {
    // Sökningen tar även hyllplatsen i anteckningarna, så "h4" hittar rätt.
    result = result.where(
      (a) => articleMatchesQuery(
        name: a.article.name,
        sku: a.article.sku,
        notes: a.article.notes,
        query: query,
      ),
    );
  }
  if (onlyToOrder) {
    result = result.where((a) {
      final suggestion = suggestOrder(
        targetQuantity: a.article.targetQuantity,
        countedQuantity: a.lastCountedQuantity,
        manualOrder: a.article.manualOrder,
        orderedAt: a.article.orderedAt,
      );
      return suggestion != null;
    });
  }
  if (onlyUncounted && sessionCounts != null) {
    result = result.where((a) => !sessionCounts.containsKey(a.article.id));
  }
  if (onlyOrderNow && orderNowIds != null) {
    result = result.where((a) => orderNowIds.contains(a.article.id));
  }
  if (onlyCountSoon && countSoonIds != null) {
    result = result.where((a) => countSoonIds.contains(a.article.id));
  }
  if (onlyBelowTarget) {
    result = result.where((a) {
      final counted = sessionCounts != null
          ? sessionCounts[a.article.id]
          : a.lastCountedQuantity;
      return counted != null && counted < a.article.targetQuantity;
    });
  }
  final filtered = result.toList();
  if (shelfOrder) {
    // Hyllordning vinner över "minst kvar först": den följer gången i lagret.
    filtered.sort((a, b) {
      final byShelf = compareShelfLabels(
        articleLocation(a.article.notes),
        articleLocation(b.article.notes),
      );
      if (byShelf != 0) return byShelf;
      return a.article.name.toLowerCase().compareTo(
            b.article.name.toLowerCase(),
          );
    });
  } else if (lowestCountedFirst) {
    // Artiklar som aldrig räknats hamnar sist: de är inte "slut".
    filtered.sort((a, b) {
      final countA = a.lastCountedQuantity ?? double.infinity;
      final countB = b.lastCountedQuantity ?? double.infinity;
      final byCount = countA.compareTo(countB);
      if (byCount != 0) return byCount;
      return a.article.name.toLowerCase().compareTo(
            b.article.name.toLowerCase(),
          );
    });
  }
  return filtered;
}

/// Första artikeln i [articles] som saknar räkning, eller null när alla är
/// räknade. Används av "Nästa oräknade" i räkneläget.
String? firstUncountedArticleId(
  List<ArticleView> articles,
  Map<String, double> counts,
) {
  for (final view in articles) {
    if (!counts.containsKey(view.article.id)) return view.article.id;
  }
  return null;
}

bool articleListFiltersActive({
  required String searchQuery,
  required SupplierFilter supplierFilter,
  required bool onlyToOrder,
  bool onlyOrderNow = false,
  bool onlyCountSoon = false,
  bool lowestCountedFirst = false,
  bool shelfOrder = false,
}) {
  return searchQuery.trim().isNotEmpty ||
      supplierFilter != SupplierFilter.all ||
      onlyToOrder ||
      onlyOrderNow ||
      onlyCountSoon ||
      lowestCountedFirst ||
      shelfOrder;
}

final articlesProvider = StreamProvider<List<ArticleView>>((ref) {
  ref.watch(bootstrapProvider);
  return ref.watch(articleRepositoryProvider).watchArticlesWithLatestCounts();
});

final leadTimeStoreProvider = Provider<LeadTimeStore>((ref) {
  return LeadTimeStore(ref.watch(databaseProvider));
});

/// Leveranstider per leverantör. Strömmar från `syncMeta`, så prognosen räknas
/// om direkt när de ändras i inställningarna.
final leadTimesProvider = StreamProvider<Map<Supplier, LeadTime>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.syncMeta).watch().map(
        (rows) => leadTimesFromMeta({
          for (final row in rows) row.key: row.value,
        }),
      );
});

/// Förbrukning per dag och när nästa beställning bör göras, per artikel.
///
/// Underlaget är de avslutade inventeringarna. Artiklar utan användbart
/// underlag saknas i kartan.
final restockForecastsProvider =
    FutureProvider.autoDispose<Map<String, RestockForecast>>((ref) async {
  ref.watch(bootstrapProvider);
  final leadTimes =
      ref.watch(leadTimesProvider).asData?.value ?? defaultLeadTimes;
  final histories = await ref.watch(articleRepositoryProvider).countHistories();
  final views = await ref.watch(articlesProvider.future);
  final now = DateTime.now();
  final result = <String, RestockForecast>{};
  for (final view in views) {
    final snapshots =
        histories[view.article.id] ?? const <ArticleCountSnapshot>[];
    final forecast = forecastFor(
      samples: [
        for (final snapshot in snapshots)
          ConsumptionSample(at: snapshot.countedAt, quantity: snapshot.quantity),
      ],
      currentQuantity: view.lastCountedQuantity,
      leadTime: leadTimes[view.supplier] ?? rajapackLeadTime,
      now: now,
    );
    if (forecast.isEmpty) continue;
    result[view.article.id] = forecast;
  }
  return result;
});

/// Artiklar sorterade efter när lagret tar slut – grunden för översikten
/// "Borde inventeras snart" i inventeringsfliken.
final countPriorityProvider = Provider<List<CountPriority<ArticleView>>>((ref) {
  final views = ref.watch(articlesProvider).asData?.value;
  final forecasts = ref.watch(restockForecastsProvider).asData?.value;
  if (views == null || forecasts == null) return const [];
  return rankByRunningOut<ArticleView>(
    items: views,
    idOf: (view) => view.article.id,
    forecasts: forecasts,
  );
});

/// Hur många dagar framåt som räknas som "borde inventeras snart".
const countSoonDays = 14;

/// Artiklar vars lager tar slut inom [countSoonDays] dagar. Null så länge
/// prognosen räknas, så filtret inte visar en tom lista medan underlaget hämtas.
final countSoonArticleIdsProvider = Provider<Set<String>?>((ref) {
  final ranked = ref.watch(countPriorityProvider);
  if (ref.watch(restockForecastsProvider).isLoading) return null;
  return {
    for (final entry in ranked)
      if (entry.daysLeft <= countSoonDays) entry.item.article.id,
  };
});

/// Id:n för artiklar som behöver beställas nu. Null så länge prognosen räknas,
/// så filtret inte visar en tom lista medan underlaget hämtas.
final orderNowArticleIdsProvider = Provider<Set<String>?>((ref) {
  final forecasts = ref.watch(restockForecastsProvider).asData?.value;
  if (forecasts == null) return null;
  return {
    for (final entry in forecasts.entries)
      if (entry.value.orderNow) entry.key,
  };
});

final homeFilteredArticlesProvider = Provider<AsyncValue<List<ArticleView>>>((ref) {
  final filter = ref.watch(supplierFilterProvider);
  final query = ref.watch(homeSearchQueryProvider);
  final onlyToOrder = ref.watch(onlyToOrderFilterProvider);
  final onlyOrderNow = ref.watch(onlyOrderNowFilterProvider);
  final orderNowIds = ref.watch(orderNowArticleIdsProvider);
  final onlyCountSoon = ref.watch(onlyCountSoonFilterProvider);
  final countSoonIds = ref.watch(countSoonArticleIdsProvider);
  final lowestFirst = ref.watch(lowestCountedFirstProvider);
  return ref.watch(articlesProvider).whenData(
        (list) => filterArticleList(
          list,
          supplierFilter: filter,
          searchQuery: query,
          onlyToOrder: onlyToOrder,
          onlyOrderNow: onlyOrderNow,
          orderNowIds: orderNowIds,
          onlyCountSoon: onlyCountSoon,
          countSoonIds: countSoonIds,
          lowestCountedFirst: lowestFirst,
        ),
      );
});

/// Artiklar som behöver beställas nu enligt prognosen, för en avslutad
/// inventering. Används i sammanfattningen direkt efter avslutad räkning.
final sessionForecastOrdersProvider = FutureProvider.autoDispose
    .family<List<ForecastOrder>, String>((ref, sessionId) async {
  ref.watch(bootstrapProvider);
  final leadTimes =
      ref.watch(leadTimesProvider).asData?.value ?? defaultLeadTimes;
  final histories = await ref.watch(articleRepositoryProvider).countHistories();
  final lines =
      await ref.watch(inventoryRepositoryProvider).summaryForSession(sessionId);
  final now = DateTime.now();
  final orders = <ForecastOrder>[];
  for (final line in lines) {
    final supplier =
        Supplier.tryParse(line.article.supplier) ?? Supplier.rajapack;
    final leadTime = leadTimes[supplier] ?? rajapackLeadTime;
    final forecast = forecastFor(
      samples: [
        for (final snapshot
            in histories[line.article.id] ?? const <ArticleCountSnapshot>[])
          ConsumptionSample(
            at: snapshot.countedAt,
            quantity: snapshot.quantity,
          ),
      ],
      currentQuantity: line.countedQuantity,
      leadTime: leadTime,
      now: now,
    );
    if (!forecast.orderNow) continue;
    orders.add(
      ForecastOrder(
        line: line,
        leadTime: leadTime,
        forecast: forecast,
        suggestedQuantity: suggestedOrderQuantity(
          forecast: forecast,
          currentQuantity: line.countedQuantity,
          leadTime: leadTime,
        ),
      ),
    );
  }
  orders.sort((a, b) {
    final byDays = (a.forecast.daysOfCover ?? 0)
        .compareTo(b.forecast.daysOfCover ?? 0);
    if (byDays != 0) return byDays;
    return a.article.name.compareTo(b.article.name);
  });
  return orders;
});

final activeSessionProvider = StreamProvider<InventorySession?>((ref) {
  ref.watch(bootstrapProvider);
  return ref.watch(inventoryRepositoryProvider).watchActiveSession();
});

final activeSessionCountsProvider = StreamProvider<Map<String, double>>((ref) {
  final session = ref.watch(activeSessionProvider).asData?.value;
  if (session == null) {
    return Stream<Map<String, double>>.value(const {});
  }
  return ref
      .watch(inventoryRepositoryProvider)
      .watchLinesForSession(session.id)
      .map((lines) => {for (final l in lines) l.articleId: l.countedQuantity});
});

final inventoryFilteredArticlesProvider =
    Provider<AsyncValue<List<ArticleView>>>((ref) {
  final query = ref.watch(inventorySearchQueryProvider);
  final onlyUncounted = ref.watch(onlyUncountedFilterProvider);
  final onlyBelowTarget = ref.watch(onlyBelowTargetFilterProvider);
  final lowestFirst = ref.watch(lowestCountedFirstProvider);
  final shelfOrder = ref.watch(shelfOrderProvider);
  final counts = ref.watch(activeSessionCountsProvider).asData?.value ?? const {};
  return ref.watch(articlesProvider).whenData(
        (list) => filterArticleList(
          list,
          supplierFilter: SupplierFilter.all,
          searchQuery: query,
          onlyToOrder: false,
          onlyUncounted: onlyUncounted,
          onlyBelowTarget: onlyBelowTarget,
          lowestCountedFirst: lowestFirst,
          shelfOrder: shelfOrder,
          sessionCounts: counts,
        ),
      );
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
      if (view.article.orderedAt != null) continue;
      final suggestion = suggestOrder(
        targetQuantity: view.article.targetQuantity,
        countedQuantity: view.lastCountedQuantity,
        manualOrder: view.article.manualOrder,
        orderedAt: view.article.orderedAt,
      );
      if (suggestion != null) {
        lines.add(OrderLineView(article: view, suggestion: suggestion));
      }
    }
    return lines;
  });
});

final onTheWayLinesProvider = Provider<AsyncValue<List<ArticleView>>>((ref) {
  return ref.watch(articlesProvider).whenData(
        (views) => views
            .where((view) => view.article.orderedAt != null)
            .toList(growable: false),
      );
});

/// Avslutade inventeringar för en artikel, nyast först. Underlag för
/// förbrukning, "räcker X veckor" och föreslaget mål.
///
/// `autoDispose` så att historiken hämtas om varje gång vyn öppnas — annars
/// skulle den ligga kvar med gamla siffror efter en avslutad inventering.
final articleHistoryProvider = FutureProvider.autoDispose
    .family<List<ArticleCountSnapshot>, String>((ref, articleId) {
  ref.watch(bootstrapProvider);
  return ref.watch(articleRepositoryProvider).countHistory(articleId);
});

/// Räknat antal per artikel i en avslutad inventering, för jämförelser.
final sessionCountsProvider = FutureProvider.family<Map<String, double>, String>(
  (ref, sessionId) {
    ref.watch(bootstrapProvider);
    return ref.watch(inventoryRepositoryProvider).linesForSession(sessionId);
  },
);

final completedSessionsProvider = FutureProvider<List<InventorySession>>((ref) {
  ref.watch(bootstrapProvider);
  return ref.watch(inventoryRepositoryProvider).completedSessions();
});
