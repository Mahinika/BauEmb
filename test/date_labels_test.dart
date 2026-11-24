import 'package:flutter_test/flutter_test.dart';

import 'package:bau_emb/domain/date_labels.dart';

void main() {
  final now = DateTime(2026, 11, 23, 9, 30);

  test('samma dag blir i dag, oavsett klockslag', () {
    expect(formatRelativeDay(DateTime(2026, 11, 23, 23, 50), now: now), 'i dag');
    expect(formatRelativeDay(DateTime(2026, 11, 23, 0, 5), now: now), 'i dag');
  });

  test('gårdagens räkning blir i går', () {
    expect(formatRelativeDay(DateTime(2026, 11, 22, 23, 50), now: now), 'i går');
  });

  test('några dagar bakåt blir för N dagar sedan', () {
    expect(
      formatRelativeDay(DateTime(2026, 11, 20), now: now),
      'för 3 dagar sedan',
    );
    expect(
      formatRelativeDay(DateTime(2026, 11, 18), now: now),
      'för 5 dagar sedan',
    );
  });

  test('en vecka eller mer visar datum i stället', () {
    expect(formatRelativeDay(DateTime(2026, 11, 16), now: now), '2026-11-16');
    expect(formatRelativeDay(DateTime(2026, 10, 3), now: now), '2026-10-03');
  });

  test('framtida datum faller tillbaka på datum', () {
    expect(formatRelativeDay(DateTime(2026, 11, 25), now: now), '2026-11-25');
  });
}
