import 'package:bau_emb/domain/article_search.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  bool matches(String query, {String name = 'Låda A', String sku = '100', String? notes}) {
    return articleMatchesQuery(
      name: name,
      sku: sku,
      notes: notes,
      query: query,
    );
  }

  test('namn och artikelnummer matchas som förut', () {
    expect(matches('låda'), isTrue);
    expect(matches('lada'), isTrue);
    expect(matches('100'), isTrue);
    expect(matches('pall'), isFalse);
  });

  test('tom sökning matchar allt', () {
    expect(matches(''), isTrue);
    expect(matches('   '), isTrue);
  });

  test('hyllplatsen går att söka med kortform', () {
    expect(matches('h4', notes: 'Hylla 4'), isTrue);
    expect(matches('hylla 4', notes: 'Hylla 4'), isTrue);
    expect(matches('h5', notes: 'Hylla 4'), isFalse);
    expect(matches('g2', notes: 'Gång 2'), isTrue);
    expect(matches('gang2', notes: 'Gång 2'), isTrue);
  });

  test('anteckning utan hyllplats matchar fortfarande', () {
    expect(matches('trasig', notes: 'Trasig kartong'), isTrue);
    expect(matches('h4', notes: 'Trasig kartong'), isFalse);
  });

  test('artikel utan anteckning kraschar inte', () {
    expect(matches('h4'), isFalse);
  });

  test('articleLocation tar första raden och trimmar', () {
    expect(articleLocation(null), isNull);
    expect(articleLocation('   '), isNull);
    expect(articleLocation('  Hylla 4 \n extra text'), 'Hylla 4');
  });

  test('notesWithLocation sätter hyllplats utan att tappa noteringar', () {
    expect(notesWithLocation(notes: null, location: 'Hylla 4'), 'Hylla 4');
    expect(
      notesWithLocation(notes: '  ', location: ' Hylla 6 '),
      'Hylla 6',
    );
    // Gammal hyllplats byts ut, resten behålls.
    expect(
      notesWithLocation(notes: 'Hylla 4\nTrasig kartong', location: 'Hylla 5'),
      'Hylla 5\nTrasig kartong',
    );
    // Fritext på första raden behålls som en extra rad.
    expect(
      notesWithLocation(notes: 'Trasig kartong', location: 'Hylla 4'),
      'Hylla 4\nTrasig kartong',
    );
  });

  test('notesWithLocation tar bort bara hyllplatsen', () {
    expect(
      notesWithLocation(notes: 'Hylla 4\nTrasig kartong', location: ''),
      'Trasig kartong',
    );
    expect(notesWithLocation(notes: 'Hylla 4', location: '  '), isNull);
    expect(notesWithLocation(notes: null, location: ''), isNull);
  });

  test('notesWithLocation lämnar anteckningen orörd när inget ändrats', () {
    expect(
      notesWithLocation(notes: 'Trasig kartong', location: 'Trasig kartong'),
      'Trasig kartong',
    );
  });
}
