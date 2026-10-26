import 'package:bau_emb/data/catalog_import.dart';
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
}
