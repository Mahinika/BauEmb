import 'dart:io';

import 'package:bau_emb/data/product_lookup/pacson_box_catalog.dart';
import 'package:bau_emb/data/product_lookup/rajapack_box_search.dart';
import 'package:bau_emb/domain/box_dimensions.dart';
import 'package:bau_emb/domain/box_finder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseRajapackDimSearchHtml reads SKU and dimensions', () {
    final html =
        File('test/fixtures/rajapack/dim_search_snippet.html').readAsStringSync();
    final raw = parseRajapackDimSearchHtml(html);
    expect(raw, hasLength(2));
    expect(raw.first.sku, 'CAS216');

    final need = parseDimensionQuery('300x200x150')!;
    final ranked = rankBoxCandidates(requested: need, items: raw, limit: 5);
    expect(ranked.first.sku, 'CAS216');
    expect(ranked.first.fits, isTrue);
  });

  test('parsePacsonBoxListHtml reads list rows', () {
    final html = File('test/fixtures/pacson/slitslador_list_snippet.html')
        .readAsStringSync();
    final items = parsePacsonBoxListHtml(html);
    expect(items, hasLength(2));
    expect(items.first.sku, '790060');
    expect(items.first.name, contains('Wellåda slits'));
    expect(items.first.name, isNot(contains('dataLayer')));

    final need = parseDimensionQuery('200x200x150')!;
    final ranked = rankBoxCandidates(requested: need, items: items);
    expect(ranked.first.sku, '790060');
    expect(ranked.first.fits, isTrue);
  });
}
