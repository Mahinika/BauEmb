import 'package:bau_emb/data/catalog_import.dart';
import 'package:bau_emb/domain/article_limits.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseCatalogJson accepts array', () {
    const json = '''
[
  {
    "supplier": "rajapack",
    "sku": "A1",
    "name": "Test",
    "unit": "pallet",
    "piecesPerPallet": 100,
    "targetQuantity": 2
  }
]
''';
    final result = parseCatalogJson(json);
    expect(result.errors, isEmpty);
    expect(result.rows, hasLength(1));
    expect(result.rows.first.sku, 'A1');
    expect(result.rows.first.piecesPerPallet, 100);
  });

  test('parseCatalogCsv reads semicolon file', () {
    const csv = '''
supplier;sku;name;unit;targetQuantity;piecesPerPallet
pacson;P2;Namn;st;50;10
''';
    final result = parseCatalogCsv(csv);
    expect(result.errors, isEmpty);
    expect(result.rows.first.supplier.name, 'pacson');
    expect(result.rows.first.unit.name, 'piece');
    expect(result.rows.first.targetQuantity, 50);
  });

  test('parseCatalogJson reports bad supplier', () {
    final result = parseCatalogJson(
      '[{"supplier":"x","sku":"1","name":"n","targetQuantity":1}]',
    );
    expect(result.rows, isEmpty);
    expect(result.errors, isNotEmpty);
  });

  test('parseCatalogCsv ignores a UTF-8 BOM from Excel', () {
    final bom = String.fromCharCode(0xFEFF);
    const body = 'supplier;sku;name;targetQuantity\nrajapack;A1;Kartong;2\n';
    final result = parseCatalogCsv('$bom$body');

    expect(result.errors, isEmpty);
    expect(result.rows, hasLength(1));
    expect(result.rows.first.sku, 'A1');
    expect(result.rows.first.targetQuantity, 2);
  });

  test('parseCatalogCsv handles quoting, escapes and embedded newlines', () {
    const csv = 'supplier;sku;name;notes;targetQuantity\n'
        'rajapack;A1;"Kartong ""stor""; 30x20";"rad 1\nrad 2";7\n';

    final result = parseCatalogCsv(csv);
    expect(result.errors, isEmpty);
    expect(result.rows, hasLength(1));
    expect(result.rows.first.name, 'Kartong "stor"; 30x20');
    expect(result.rows.first.notes, 'rad 1\nrad 2');
    expect(result.rows.first.targetQuantity, 7);
  });

  test('parseCatalogCsv accepts CRLF line endings', () {
    const csv = 'supplier,sku,name,targetQuantity\r\n'
        'pacson,P9,Kartong,4\r\n';

    final result = parseCatalogCsv(csv);
    expect(result.errors, isEmpty);
    expect(result.rows.single.sku, 'P9');
  });

  test('parseCatalogCsv rejects values the Firestore rules would reject', () {
    final tooLongName = 'x' * (ArticleLimits.nameMaxLength + 1);
    final result = parseCatalogCsv(
      'supplier;sku;name;targetQuantity\nrajapack;A1;$tooLongName;2\n',
    );

    expect(result.rows, isEmpty);
    expect(result.errors, hasLength(1));
  });

  test('parseCatalogCsv rejects a product URL without http(s)', () {
    final result = parseCatalogCsv(
      'supplier;sku;name;targetQuantity;productUrl\n'
      'rajapack;A1;Kartong;2;www.rajapack.se/x\n',
    );

    expect(result.rows, isEmpty);
    expect(result.errors, isNotEmpty);
  });
}
