import 'package:bau_emb/domain/pending_delete.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nyckel kan läsas tillbaka', () {
    final key = pendingDeleteKey(articleDeleteKind, 'artikel-1');
    expect(key, 'pendingDelete:article:artikel-1');
    final parsed = parsePendingDeleteKey(key);
    expect(parsed?.kind, 'article');
    expect(parsed?.id, 'artikel-1');
  });

  test('rad-id med kolon bevaras hela', () {
    final parsed = parsePendingDeleteKey(
      pendingDeleteKey(lineDeleteKind, 's1_a:b'),
    );
    expect(parsed?.id, 's1_a:b');
  });

  test('raderade inventeringar har eget slag', () {
    final parsed = parsePendingDeleteKey(
      pendingDeleteKey(sessionDeleteKind, 'sess-1'),
    );
    expect(parsed?.kind, 'session');
    expect(parsed?.id, 'sess-1');
    expect(
      parsePendingDeletes({pendingDeleteKey(sessionDeleteKind, 's1'): '2026-01-01T10:00:00.000Z'})
          .single
          .kind,
      sessionDeleteKind,
    );
  });

  test('främmande och trasiga nycklar ignoreras', () {
    expect(parsePendingDeleteKey('lastSyncedAt'), isNull);
    expect(parsePendingDeleteKey('pendingDelete:article'), isNull);
    expect(parsePendingDeleteKey('pendingDelete:okänd:1'), isNull);
    expect(parsePendingDeleteKey('pendingDelete::1'), isNull);
  });

  test('raderingar plockas ut och sorteras på tid', () {
    final pending = parsePendingDeletes({
      'pendingDelete:line:s1_a': '2026-01-01T10:00:00.000Z',
      'pendingDelete:article:a1': '2026-01-01T11:00:00.000Z',
      'lastSyncedAt': '2026-01-01T12:00:00.000Z',
      'pendingDelete:article:trasig': 'inte-ett-datum',
    });
    expect(pending.length, 2);
    expect(pending.first.kind, lineDeleteKind);
    expect(pending.first.id, 's1_a');
    expect(pending.last.kind, articleDeleteKind);
  });

  test('metaKey pekar på samma nyckel som lades in', () {
    final pending = PendingDelete(
      kind: articleDeleteKind,
      id: 'a1',
      deletedAt: DateTime.utc(2026, 1, 1),
    );
    expect(pending.metaKey, pendingDeleteKey(articleDeleteKind, 'a1'));
    expect(parsePendingDeleteKey(pending.metaKey)?.id, 'a1');
  });
}
