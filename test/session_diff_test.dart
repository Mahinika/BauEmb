import 'package:bau_emb/domain/session_diff.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lika räkningar ger ingen skillnad', () {
    expect(compareSessionCounts(before: {'a': 5}, after: {'a': 5}), isEmpty);
  });

  test('flyttalsbrus under toleransen ignoreras', () {
    expect(
      compareSessionCounts(before: {'a': 5}, after: {'a': 5.00001}),
      isEmpty,
    );
  });

  test('ökning och minskning får rätt delta, störst först', () {
    final diffs = compareSessionCounts(
      before: {'a': 5, 'b': 10},
      after: {'a': 8, 'b': 4},
    );
    expect(diffs.map((d) => d.articleId).toList(), ['b', 'a']);
    expect(diffs.first.delta, -6);
    expect(diffs.last.delta, 3);
  });

  test('nya och borttagna artiklar hamnar överst', () {
    final diffs = compareSessionCounts(
      before: {'a': 5},
      after: {'b': 2},
    );
    expect(diffs.length, 2);
    expect(diffs.first.articleId, 'b');
    expect(diffs.first.isNew, isTrue);
    expect(diffs.first.delta, isNull);
    expect(diffs.last.articleId, 'a');
    expect(diffs.last.isRemoved, isTrue);
  });
}
