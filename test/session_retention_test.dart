import 'package:bau_emb/domain/session_retention.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cutoff pekar ett år bakåt', () {
    expect(
      retentionCutoff(DateTime(2026, 11, 22)),
      DateTime(2025, 11, 22),
    );
  });

  test('cutoff kläms till månadens sista dag', () {
    expect(
      retentionCutoff(DateTime(2026, 3, 31), months: 1),
      DateTime(2026, 2, 28),
    );
    expect(
      retentionCutoff(DateTime(2026, 1, 15), months: 1),
      DateTime(2025, 12, 15),
    );
  });

  test('bara avslutade inventeringar äldre än cutoff rensas', () {
    final cutoff = DateTime(2025, 11, 22);
    final ids = sessionsOlderThan(
      [
        (id: 'gammal', completedAt: DateTime(2025, 1, 5)),
        (id: 'ny', completedAt: DateTime(2026, 5, 1)),
        (id: 'pagar', completedAt: null),
        (id: 'exakt', completedAt: cutoff),
      ],
      cutoff,
    );
    expect(ids, ['gammal']);
  });

  test('äldst först', () {
    final cutoff = DateTime(2025, 11, 22);
    final ids = sessionsOlderThan(
      [
        (id: 'b', completedAt: DateTime(2025, 6, 1)),
        (id: 'a', completedAt: DateTime(2025, 2, 1)),
      ],
      cutoff,
    );
    expect(ids, ['a', 'b']);
  });

  test('tomt underlag ger ingen rensning', () {
    expect(
      sessionsOlderThan(const [], retentionCutoff(DateTime(2026, 11, 22))),
      isEmpty,
    );
  });
}
