import 'pending_delete.dart';

/// Sanningen om synken: när den senast gick igenom och hur många raderingar
/// som fortfarande väntar på uppkoppling.
class SyncStatus {
  const SyncStatus({this.lastSyncedAt, this.pendingDeletes = 0});

  final DateTime? lastSyncedAt;
  final int pendingDeletes;

  bool get hasPending => pendingDeletes > 0;

  /// Inget att visa: aldrig synkad och inget i kön.
  bool get isEmpty => lastSyncedAt == null && pendingDeletes == 0;

  /// Byggs ur `syncMeta`-tabellen (nyckel → värde). Trasiga värden ignoreras
  /// hellre än att statusraden kraschar.
  factory SyncStatus.fromMeta(Map<String, String> rows) {
    final raw = rows['lastSyncedAt'];
    return SyncStatus(
      lastSyncedAt: raw == null ? null : DateTime.tryParse(raw),
      pendingDeletes: parsePendingDeletes(rows).length,
    );
  }
}
