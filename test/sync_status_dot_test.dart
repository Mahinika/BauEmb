import 'package:bau_emb/domain/sync_status.dart';
import 'package:bau_emb/features/home/sync_status_dot.dart';
import 'package:bau_emb/theme/bauhaus_theme.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 23, 12);

  test('grön när allt är synkat nyss', () {
    final status = SyncStatus(
      lastSyncedAt: now.subtract(const Duration(minutes: 5)),
    );
    expect(syncDotColor(status, now: now), BauhausColors.statusOk);
  });

  test('gul när det aldrig synts', () {
    expect(syncDotColor(const SyncStatus(), now: now), BauhausColors.yellow);
  });

  test('gul när senaste synken är gammal', () {
    final status = SyncStatus(
      lastSyncedAt: now.subtract(const Duration(hours: 2)),
    );
    expect(syncDotColor(status, now: now), BauhausColors.yellow);
  });

  test('röd när raderingar väntar, även om synken är ny', () {
    final status = SyncStatus(
      lastSyncedAt: now.subtract(const Duration(minutes: 1)),
      pendingDeletes: 2,
    );
    expect(syncDotColor(status, now: now), BauhausColors.red);
  });
}
