import 'package:bau_emb/domain/count_priority.dart';
import 'package:bau_emb/domain/restock_forecast.dart';
import 'package:flutter_test/flutter_test.dart';

RestockForecast _cover(int days) => RestockForecast(
      usagePerDay: 10,
      daysOfCover: days,
    );

void main() {
  test('den som tar slut först hamnar överst', () {
    final ranked = rankByRunningOut<String>(
      items: ['a', 'b', 'c'],
      idOf: (id) => id,
      forecasts: {
        'a': _cover(9),
        'b': _cover(1),
        'c': _cover(4),
      },
    );

    expect(ranked.map((entry) => entry.item).toList(), ['b', 'c', 'a']);
    expect(ranked.first.daysLeft, 1);
    expect(ranked.first.isUrgent, isTrue);
    expect(ranked.last.isUrgent, isFalse);
  });

  test('artiklar utan prognos hoppas över', () {
    final ranked = rankByRunningOut<String>(
      items: ['a', 'b'],
      idOf: (id) => id,
      forecasts: {'a': _cover(3), 'b': const RestockForecast()},
    );

    expect(ranked.map((entry) => entry.item).toList(), ['a']);
  });

  test('maxDaysLeft kapar listan till det som är nära', () {
    final ranked = rankByRunningOut<String>(
      items: ['a', 'b'],
      idOf: (id) => id,
      forecasts: {'a': _cover(2), 'b': _cover(40)},
      maxDaysLeft: 30,
    );

    expect(ranked.map((entry) => entry.item).toList(), ['a']);
  });

  test('lika många dagar sorteras på id', () {
    final ranked = rankByRunningOut<String>(
      items: ['c', 'a', 'b'],
      idOf: (id) => id,
      forecasts: {'a': _cover(5), 'b': _cover(5), 'c': _cover(5)},
    );

    expect(ranked.map((entry) => entry.item).toList(), ['a', 'b', 'c']);
  });

  test('slut i dag räknas som akut', () {
    final ranked = rankByRunningOut<String>(
      items: ['a'],
      idOf: (id) => id,
      forecasts: {'a': _cover(0)},
    );

    expect(ranked.single.isUrgent, isTrue);
    expect(ranked.single.daysLeft, 0);
  });
}
