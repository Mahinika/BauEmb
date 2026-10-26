enum MergeChoice { takeRemote, pushLocal, deleteLocal, unchanged }

const syncClockSkew = Duration(milliseconds: 1500);

bool isMeaningfullyNewer(DateTime newer, DateTime older) {
  return newer.difference(older) > syncClockSkew;
}

/// Decides how one record should be reconciled.
///
/// A null [localUpdatedAt] or [remoteUpdatedAt] means that copy does not exist.
/// [deletedAt] is a tombstone. The newest timestamp wins. Times within
/// [syncClockSkew] count as the same moment so second-precision local clocks
/// do not bounce a record back and forth.
MergeChoice chooseMerge({
  required DateTime? localUpdatedAt,
  required DateTime? remoteUpdatedAt,
  required DateTime? deletedAt,
}) {
  final hasLocal = localUpdatedAt != null;
  final hasRemote = remoteUpdatedAt != null;
  final remoteBeatsTombstone = hasRemote &&
      (deletedAt == null ||
          isMeaningfullyNewer(remoteUpdatedAt, deletedAt));
  final localBeatsTombstone = hasLocal &&
      (deletedAt == null || isMeaningfullyNewer(localUpdatedAt, deletedAt));

  if (deletedAt != null && !remoteBeatsTombstone && !localBeatsTombstone) {
    return hasLocal ? MergeChoice.deleteLocal : MergeChoice.unchanged;
  }

  if (hasRemote &&
      (!hasLocal || isMeaningfullyNewer(remoteUpdatedAt, localUpdatedAt))) {
    return MergeChoice.takeRemote;
  }
  if (hasLocal &&
      (!hasRemote || isMeaningfullyNewer(localUpdatedAt, remoteUpdatedAt))) {
    return MergeChoice.pushLocal;
  }
  return MergeChoice.unchanged;
}
