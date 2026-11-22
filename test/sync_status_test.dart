import 'package:bau_emb/domain/sync_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('läser senast synkad och antal väntande raderingar', () {
    final status = SyncStatus.fromMeta({
      'lastSyncedAt': '2026-01-01T10:00:00.000Z',
      'pendingDelete:article:a1': '2026-01-01T09:00:00.000Z',
      'pendingDelete:line:s1_a': '2026-01-01T09:30:00.000Z',
      'annat': 'strunt',
    });
    expect(status.lastSyncedAt, DateTime.utc(2026, 1, 1, 10));
    expect(status.pendingDeletes, 2);
    expect(status.hasPending, isTrue);
    expect(status.isEmpty, isFalse);
  });

  test('tom meta ger tom status', () {
    final status = SyncStatus.fromMeta({});
    expect(status.lastSyncedAt, isNull);
    expect(status.hasPending, isFalse);
    expect(status.isEmpty, isTrue);
  });

  test('trasigt datum ger ingen tidsstämpel', () {
    final status = SyncStatus.fromMeta({'lastSyncedAt': 'igår'});
    expect(status.lastSyncedAt, isNull);
    expect(status.isEmpty, isTrue);
  });

  test('bara väntande raderingar räcker för att visa status', () {
    final status = SyncStatus.fromMeta({
      'pendingDelete:article:a1': '2026-01-01T09:00:00.000Z',
    });
    expect(status.isEmpty, isFalse);
    expect(status.hasPending, isTrue);
  });
}
