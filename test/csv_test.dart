import 'package:bau_emb/domain/csv.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rader och celler fogas ihop med semikolon', () {
    expect(
      buildCsv([
        ['Artikel', 'Före'],
        ['Tejp', '12'],
      ]),
      'Artikel;Före\nTejp;12',
    );
  });

  test('celler med semikolon citattecknas', () {
    expect(buildCsv([['Tejp; 50 m', '4']]), '"Tejp; 50 m";4');
  });

  test('citattecken dubbleras', () {
    expect(buildCsv([['Tejp "Extra"', '1']]), '"Tejp ""Extra""";1');
  });

  test('radbrytning i cell citattecknas', () {
    expect(buildCsv([['rad1\nrad2']]), '"rad1\nrad2"');
  });

  test('tomma celler lämnas tomma', () {
    expect(buildCsv([['', '']]), ';');
  });
}
