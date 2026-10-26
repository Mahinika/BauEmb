import 'dart:convert';

import '../../domain/inventory_unit.dart';
import '../../domain/product_lookup_result.dart';
import 'html_parse_utils.dart';
import 'lookup_http_client.dart';

/// Offentlig söknyckel från rajapack.se (Algolia, avsedd för klient-sök).
const _algoliaAppId = '373CO1NJBF';
const _algoliaApiKey = '81c7a2048f1b96757a2941bd65104a46';
const _algoliaIndex = 'prod_raja_se_product_algolia_sv';

class RajapackLookup {
  RajapackLookup(this._http);

  final LookupHttpClient _http;

  Future<ProductLookupResponse> lookup(String sku) async {
    final normalized = sku.trim();
    if (normalized.isEmpty) {
      throw ProductLookupException('Artikelnummer saknas');
    }

    final hits = await _searchAlgolia(normalized);
    if (hits.isEmpty) {
      throw ProductLookupException(
        'Ingen Rajapack-artikel hittades för "$normalized"',
      );
    }

    final candidates = <ProductLookupResult>[];
    for (final hit in hits) {
      final base = rajapackAlgoliaHitToResult(hit, normalized);
      if (base == null) continue;
      candidates.add(await _enrichFromProductPage(base));
    }

    if (candidates.isEmpty) {
      throw ProductLookupException(
        'Kunde inte tolka Rajapack-svaret för "$normalized"',
      );
    }

    return ProductLookupResponse(candidates: _dedupe(candidates));
  }

  Future<List<Map<String, dynamic>>> _searchAlgolia(String sku) async {
    final uri = Uri.https(
      '$_algoliaAppId-dsn.algolia.net',
      '/1/indexes/$_algoliaIndex',
      {
        'query': sku,
        'hitsPerPage': '8',
        'restrictSearchableAttributes': 'ID_SKU,SKURAJA_PDT,sku_PDT',
        'filters': 'SpecialProductFlag: false',
      },
    );

    final body = await _http.getBody(
      uri,
      headers: {
        'X-Algolia-Application-Id': _algoliaAppId,
        'X-Algolia-API-Key': _algoliaApiKey,
      },
    );

    final decoded = jsonDecode(body) as Map<String, dynamic>;
    final hits = decoded['hits'];
    if (hits is! List) return [];
    return hits.whereType<Map<String, dynamic>>().toList();
  }

}

ProductLookupResult? rajapackAlgoliaHitToResult(
  Map<String, dynamic> hit,
  String requestedSku,
) {
    final skuList = hit['SKURAJA'];
    String? resolvedSku;
    if (skuList is List && skuList.isNotEmpty) {
      resolvedSku = skuList.first.toString();
    }
    resolvedSku ??= hit['objectID']?.toString();
    if (resolvedSku == null) return null;

    if (!skuMatches(resolvedSku, requestedSku) &&
        !skuMatches(hit['objectID']?.toString() ?? '', requestedSku)) {
      return null;
    }

    final name = hit['name']?.toString().trim();
    if (name == null || name.isEmpty) return null;

    final url = hit['ProductPageLink']?.toString().trim() ??
        absoluteRajapackUrl(hit['ProductPageLinkRelativeShort']?.toString());

    if (url == null || url.isEmpty) {
      return null;
    }

    final packaging = hit['PackagingLineLegacy']?.toString().toLowerCase() ?? '';
    InventoryUnit? unitHint;
    if (packaging.contains('pall')) {
      unitHint = InventoryUnit.pallet;
    } else if (packaging.contains('styck') || packaging.contains('st')) {
      unitHint = InventoryUnit.piece;
    }

    return ProductLookupResult(
      sku: resolvedSku,
      name: name,
      productUrl: url,
      unitHint: unitHint,
      warnings: const [],
    );
  }

String? absoluteRajapackUrl(String? relative) {
  if (relative == null || relative.isEmpty) return null;
  if (relative.startsWith('http')) return relative;
  return 'https://www.rajapack.se$relative';
}

extension on RajapackLookup {
  List<ProductLookupResult> _dedupe(List<ProductLookupResult> list) {
    final seen = <String>{};
    return list.where((r) => seen.add(normalizeSkuKey(r.sku))).toList();
  }

  Future<ProductLookupResult> _enrichFromProductPage(
    ProductLookupResult result,
  ) async {
    try {
      final html = await _http.getBody(Uri.parse(result.productUrl));
      if (htmlLooksLikeBotBlock(html)) return result;
      final ppp = parsePiecesPerPalletFromText(html);
      if (ppp == null) return result;
      return ProductLookupResult(
        sku: result.sku,
        name: result.name,
        productUrl: result.productUrl,
        piecesPerPallet: ppp,
        unitHint: InventoryUnit.pallet,
        warnings: result.warnings,
      );
    } catch (_) {
      return result;
    }
  }
}
