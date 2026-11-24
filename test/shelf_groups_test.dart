import 'package:bau_emb/domain/shelf_groups.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('två hyllor ger rubrik per hylla med räknade artiklar', () {
    final locations = <int, String?>{0: 'Hylla 4', 1: 'Hylla 4', 2: 'Hylla 5'};
    final counted = <int>{0};

    final rows = shelfRowsFor(
      articleCount: 3,
      locationOf: (i) => locations[i],
      isCounted: counted.contains,
    );

    expect(rows.length, 5);
    expect(rows[0].isHeader, isTrue);
    expect(rows[0].shelf, 'Hylla 4');
    expect(rows[0].counted, 1);
    expect(rows[0].total, 2);
    expect(rows[1].articleIndex, 0);
    expect(rows[2].articleIndex, 1);
    expect(rows[3].shelf, 'Hylla 5');
    expect(rows[3].counted, 0);
    expect(rows[3].total, 1);
    expect(rows[4].articleIndex, 2);
  });

  test('en enda hylla ger platt lista utan rubriker', () {
    final rows = shelfRowsFor(
      articleCount: 2,
      locationOf: (i) => 'Hylla 4',
      isCounted: (i) => false,
    );

    expect(rows.length, 2);
    expect(rows.every((row) => !row.isHeader), isTrue);
    expect(rows.map((row) => row.articleIndex), [0, 1]);
  });

  test('saknad hylla hamnar sist som Utan hylla', () {
    final locations = <int, String?>{0: null, 1: 'H2', 2: ''};

    final rows = shelfRowsFor(
      articleCount: 3,
      locationOf: (i) => locations[i],
      isCounted: (i) => false,
    );

    final headers = rows.where((row) => row.isHeader).toList();
    expect(headers.map((row) => row.shelf), ['H2', 'Utan hylla']);
    expect(headers[1].total, 2);
  });

  test('ordningen inom en hylla behålls och inga artiklar tappas', () {
    final locations = <int, String?>{
      0: 'H9',
      1: 'H2',
      2: 'H9',
      3: 'H2',
    };

    final rows = shelfRowsFor(
      articleCount: 4,
      locationOf: (i) => locations[i],
      isCounted: (i) => false,
    );

    expect(
      rows.where((row) => !row.isHeader).map((row) => row.articleIndex),
      [0, 2, 1, 3],
    );
  });

  shelfGroupsTests();

  test('tom lista ger inga rader', () {
    expect(
      shelfRowsFor(
        articleCount: 0,
        locationOf: (i) => null,
        isCounted: (i) => false,
      ),
      isEmpty,
    );
  });
}

void shelfGroupsTests() {
  test('grupper följer listans ordning och Utan hylla hamnar sist', () {
    final locations = <int, String?>{0: 'H9', 1: 'H2', 2: 'H9', 3: null};

    final groups = shelfGroupsFor(
      articleCount: 4,
      locationOf: (i) => locations[i],
    );

    expect(groups.map((group) => group.shelf), ['H9', 'H2', 'Utan hylla']);
    expect(groups.first.articleIndexes, [0, 2]);
    expect(groups.last.articleIndexes, [3]);
  });

  test('en enda hylla ger inga grupper', () {
    expect(
      shelfGroupsFor(articleCount: 2, locationOf: (i) => 'Hylla 4'),
      isEmpty,
    );
  });

  test('räknade artiklar per grupp', () {
    final groups = shelfGroupsFor(
      articleCount: 3,
      locationOf: (i) => i == 2 ? 'H2' : 'H1',
    );

    expect(groups.first.countedCount((i) => i == 0), 1);
    expect(groups.first.isDone((i) => i == 0), isFalse);
    expect(groups.first.isDone((i) => i <= 1), isTrue);
  });
}
