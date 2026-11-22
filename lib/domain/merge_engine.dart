import '../data/sync/merge_choice.dart';

/// Vad en merge-genomgång ska göra med en samling poster.
///
/// Ren data: inga Firestore- eller SQLite-anrop, så den går att testa rakt av.
class MergePlan {
  const MergePlan({
    required this.takeRemoteIds,
    required this.pushLocalIds,
    required this.deleteLocalIds,
  });

  /// Posterna som ska hämtas från servern.
  final List<String> takeRemoteIds;

  /// Posterna som telefonen har nyare version av.
  final List<String> pushLocalIds;

  /// Posterna som är raderade (tombstone) och ska bort lokalt.
  final List<String> deleteLocalIds;

  bool get isEmpty =>
      takeRemoteIds.isEmpty && pushLocalIds.isEmpty && deleteLocalIds.isEmpty;

  @override
  String toString() => 'MergePlan(take: ${takeRemoteIds.length}, '
      'push: ${pushLocalIds.length}, delete: ${deleteLocalIds.length})';
}

/// Räknar ut vad som ska hända med varje post.
///
/// [local] och [remote] är nycklade på dokument-id. [deletedAt] innehåller
/// tombstone-tider. Id:na behandlas i sorterad ordning så att resultatet blir
/// förutsägbart och lätt att testa.
MergePlan planMerge<T>({
  required Map<String, T> local,
  required Map<String, T> remote,
  required Map<String, DateTime> deletedAt,
  required DateTime? Function(T row) updatedAtOf,
}) {
  final ids = <String>{
    ...local.keys,
    ...remote.keys,
    ...deletedAt.keys,
  }.toList()
    ..sort();

  final takeRemote = <String>[];
  final pushLocal = <String>[];
  final deleteLocal = <String>[];

  for (final id in ids) {
    final localRow = local[id];
    final remoteRow = remote[id];
    final choice = chooseMerge(
      localUpdatedAt: localRow == null ? null : updatedAtOf(localRow),
      remoteUpdatedAt: remoteRow == null ? null : updatedAtOf(remoteRow),
      deletedAt: deletedAt[id],
    );
    switch (choice) {
      case MergeChoice.takeRemote:
        takeRemote.add(id);
      case MergeChoice.pushLocal:
        pushLocal.add(id);
      case MergeChoice.deleteLocal:
        deleteLocal.add(id);
      case MergeChoice.unchanged:
        break;
    }
  }

  return MergePlan(
    takeRemoteIds: takeRemote,
    pushLocalIds: pushLocal,
    deleteLocalIds: deleteLocal,
  );
}
