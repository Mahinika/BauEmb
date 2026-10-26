import 'package:bau_emb/data/sync/merge_choice.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final older = DateTime.utc(2026, 1, 1, 12);
  final newer = older.add(const Duration(seconds: 5));
  final almostSame = older.add(const Duration(milliseconds: 800));

  test('fjärrkopia utan lokal kopia hämtas', () {
    expect(
      chooseMerge(
        localUpdatedAt: null,
        remoteUpdatedAt: older,
        deletedAt: null,
      ),
      MergeChoice.takeRemote,
    );
  });

  test('lokal kopia utan fjärrkopia skickas upp', () {
    expect(
      chooseMerge(
        localUpdatedAt: older,
        remoteUpdatedAt: null,
        deletedAt: null,
      ),
      MergeChoice.pushLocal,
    );
  });

  test('nyare fjärrkopia vinner', () {
    expect(
      chooseMerge(
        localUpdatedAt: older,
        remoteUpdatedAt: newer,
        deletedAt: null,
      ),
      MergeChoice.takeRemote,
    );
  });

  test('tider inom klockslacket räknas som samma', () {
    expect(
      chooseMerge(
        localUpdatedAt: older,
        remoteUpdatedAt: almostSame,
        deletedAt: null,
      ),
      MergeChoice.unchanged,
    );
  });

  test('nyare tombstone tar bort lokal kopia', () {
    expect(
      chooseMerge(
        localUpdatedAt: older,
        remoteUpdatedAt: older,
        deletedAt: newer,
      ),
      MergeChoice.deleteLocal,
    );
  });

  test('återskapad lokal rad skickas upp trots äldre tombstone', () {
    expect(
      chooseMerge(
        localUpdatedAt: newer,
        remoteUpdatedAt: null,
        deletedAt: older,
      ),
      MergeChoice.pushLocal,
    );
  });

  test('tombstone utan lokal rad gör inget', () {
    expect(
      chooseMerge(
        localUpdatedAt: null,
        remoteUpdatedAt: null,
        deletedAt: older,
      ),
      MergeChoice.unchanged,
    );
  });
}
