import 'dart:convert';
import 'dart:io';

import 'package:bau_emb/data/product_lookup/html_parse_utils.dart';
import 'package:bau_emb/data/product_lookup/pacson_lookup.dart';
import 'package:bau_emb/data/product_lookup/product_lookup_enrich.dart';
import 'package:bau_emb/data/product_lookup/rajapack_lookup.dart';
import 'package:bau_emb/domain/product_lookup_result.dart';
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
    expect(result.unitPriceExVat, 3765.0);
    expect(result.priceUnitLabel, 'per styck');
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
    expect(list.first.unitPriceExVat, 40.59);
    expect(list.first.priceUnitLabel, '/ kg');
  });

  test('parsePacsonUnitCodes reads pall quantity', () {
    expect(parsePacsonUnitCodes('kg,1;rl,3;pall,480;'), 480);
  });

  test('parsePiecesPerPalletFromText', () {
    expect(parsePiecesPerPalletFromText('Antal pall (480)'), 480);
    expect(parsePiecesPerPalletFromText('120 st/pall'), 120);
    expect(parsePiecesPerPalletFromText('per pall (360)'), 360);
  });

  test('piecesPerPalletFromRajapackAlgoliaHit reads packaging line', () {
    final ppp = piecesPerPalletFromRajapackAlgoliaHit({
      'PackagingLineLegacy': 'per pall (480 st)',
    });
    expect(ppp, 480);
  });

  test('rajapackAlgoliaHitToResult includes ppp from hit', () {
    final result = rajapackAlgoliaHitToResult(
      {
        'name': 'Test',
        'SKURAJA': ['ABC1'],
        'objectID': 'ABC1',
        'ProductPageLink': 'https://www.rajapack.se/x.html',
        'PackagingLineLegacy': '120 st per pall',
      },
      'ABC1',
    );
    expect(result?.piecesPerPallet, 120);
  });

  test('parsePiecesPerPalletFromRajapackHtml reads packaging block', () {
    final html = File('test/fixtures/rajapack/product_page_ppp_snippet.html')
        .readAsStringSync();
    expect(parsePiecesPerPalletFromRajapackHtml(html), 240);
  });

  test('parsePiecesPerPalletFromPacsonHtml reads variant-data', () {
    final html = File('test/fixtures/pacson/product_page_ppp_snippet.html')
        .readAsStringSync();
    expect(parsePiecesPerPalletFromPacsonHtml(html, '731152'), 480);
  });

  test('pickLookupResult prefers exact sku', () {
    final response = ProductLookupResponse(
      candidates: [
        ProductLookupResult(
          sku: 'OTHER',
          name: 'A',
          productUrl: 'https://example.com',
        ),
        ProductLookupResult(
          sku: 'TARGET',
          name: 'B',
          productUrl: 'https://example.com/b',
          piecesPerPallet: 99,
        ),
      ],
    );
    final picked = pickLookupResult(response, 'TARGET');
    expect(picked?.piecesPerPallet, 99);
  });
}
