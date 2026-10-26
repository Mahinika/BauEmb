import 'dart:convert';
import 'dart:io';

import 'package:bau_emb/data/product_lookup/html_parse_utils.dart';
import 'package:bau_emb/data/product_lookup/pacson_lookup.dart';
import 'package:bau_emb/data/product_lookup/rajapack_lookup.dart';
import 'package:bau_emb/domain/inventory_unit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rajapackAlgoliaHitToResult maps hit', () {
    final json = File('test/fixtures/rajapack/algolia_5300132.json')
        .readAsStringSync();
    final hits = (jsonDecode(json)['hits'] as List).cast<Map<String, dynamic>>();
    final result = rajapackAlgoliaHitToResult(hits.first, '5300132');
    expect(result, isNotNull);
    expect(result!.sku, '5300132');
    expect(result.name, contains('Hyllsystem'));
    expect(result.productUrl, contains('rajapack.se'));
  });

  test('parsePacsonSearchHtml finds matching variant', () {
    final html =
        File('test/fixtures/pacson/search_731152_snippet.html').readAsStringSync();
    final list = parsePacsonSearchHtml(html, '731152');
    expect(list, hasLength(1));
    expect(list.first.sku, '731152');
    expect(list.first.piecesPerPallet, 480);
    expect(list.first.productUrl, contains('pacson.se'));
    expect(list.first.unitHint, InventoryUnit.pallet);
  });

  test('parsePacsonUnitCodes reads pall quantity', () {
    expect(parsePacsonUnitCodes('kg,1;rl,3;pall,480;'), 480);
  });

  test('parsePiecesPerPalletFromText', () {
    expect(parsePiecesPerPalletFromText('Antal pall (480)'), 480);
    expect(parsePiecesPerPalletFromText('120 st/pall'), 120);
  });
}
