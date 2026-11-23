import 'package:bau_emb/domain/merge_engine.dart';
import 'package:flutter_test/flutter_test.dart';

class _Row {
  _Row(this.updatedAt);

  final DateTime updatedAt;
}

void main() {
  DateTime at(int minute) => DateTime.utc(2026, 1, 1, 12, minute);

  test('ny post på servern hämtas ner', () {
    final plan = planMerge<_Row>(
      local: {},
      remote: {'a': _Row(at(10))},
      deletedAt: const {},
      updatedAtOf: (row) => row.updatedAt,
    );
    expect(plan.takeRemoteIds, ['a']);
    expect(plan.pushLocalIds, isEmpty);
    expect(plan.deleteLocalIds, isEmpty);
  });

  test('nyare lokal post skickas upp', () {
    final plan = planMerge<_Row>(
      local: {'a': _Row(at(10))},
      remote: {'a': _Row(at(1))},
      deletedAt: const {},
      updatedAtOf: (row) => row.updatedAt,
    );
    expect(plan.pushLocalIds, ['a']);
    expect(plan.takeRemoteIds, isEmpty);
  });

  test('servern vinner när den är nyare', () {
    final plan = planMerge<_Row>(
      local: {'a': _Row(at(1))},
      remote: {'a': _Row(at(10))},
      deletedAt: const {},
      updatedAtOf: (row) => row.updatedAt,
    );
    expect(plan.takeRemoteIds, ['a']);
  });

  test('nästan lika tider räknas som samma och rör inget', () {
    final plan = planMerge<_Row>(
      local: {'a': _Row(at(10))},
      remote: {'a': _Row(at(10).add(const Duration(milliseconds: 400)))},
      deletedAt: const {},
      updatedAtOf: (row) => row.updatedAt,
    );
    expect(plan.isEmpty, isTrue);
  });

  test('tombstone tar bort den lokala posten', () {
    final plan = planMerge<_Row>(
      local: {'a': _Row(at(1))},
      remote: {},
      deletedAt: {'a': at(10)},
      updatedAtOf: (row) => row.updatedAt,
    );
    expect(plan.deleteLocalIds, ['a']);
  });

  test('lokal ändring efter tombstone vinner över raderingen', () {
    final plan = planMerge<_Row>(
      local: {'a': _Row(at(20))},
      remote: {},
      deletedAt: {'a': at(1)},
      updatedAtOf: (row) => row.updatedAt,
    );
    expect(plan.pushLocalIds, ['a']);
    expect(plan.deleteLocalIds, isEmpty);
  });

  test('redan raderad post på båda sidor ger ingen åtgärd', () {
    final plan = planMerge<_Row>(
      local: {},
      remote: {},
      deletedAt: {'a': at(1)},
      updatedAtOf: (row) => row.updatedAt,
    );
    expect(plan.isEmpty, isTrue);
  });

  test('blandade poster sorteras och delas upp', () {
    final plan = planMerge<_Row>(
      local: {'b': _Row(at(10)), 'c': _Row(at(1)), 'd': _Row(at(1))},
      remote: {'a': _Row(at(1)), 'c': _Row(at(10))},
      deletedAt: {'d': at(5)},
      updatedAtOf: (row) => row.updatedAt,
    );
    expect(plan.pushLocalIds, ['b']);
    expect(plan.takeRemoteIds, ['a', 'c']);
    expect(plan.deleteLocalIds, ['d']);
  });
}
