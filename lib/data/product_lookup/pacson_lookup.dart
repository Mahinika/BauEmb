import '../../domain/inventory_unit.dart';
import '../../domain/product_lookup_result.dart';
import '../../domain/supplier.dart';
import 'html_parse_utils.dart';
import 'lookup_http_client.dart';
import 'product_lookup_enrich.dart';

class PacsonLookup {
  PacsonLookup(this._http);

  final LookupHttpClient _http;
  static const _base = 'https://pacson.se';

  Future<ProductLookupResponse> lookup(String sku) async {
    final normalized = sku.trim();
    if (normalized.isEmpty) {
      throw ProductLookupException('Artikelnummer saknas');
    }

    final uri = Uri.parse('$_base/sokresultat').replace(
      queryParameters: {'q': normalized},
    );
    final html = await _http.getBody(uri);
    if (htmlLooksLikeBotBlock(html)) {
      throw ProductLookupException(
        'Pacson blockerade automatisk hämtning – fyll i manuellt',
      );
    }

    final parsed = parsePacsonSearchHtml(html, normalized);
    if (parsed.isEmpty) {
      throw ProductLookupException(
        'Ingen Pacson-artikel hittades för "$normalized"',
      );
    }

    final candidates = <ProductLookupResult>[];
    for (final base in parsed) {
      candidates.add(
        await enrichPiecesPerPallet(Supplier.pacson, _http, base),
      );
    }

    return ProductLookupResponse(candidates: candidates);
  }
}

/// Exponeras för enhetstester med fixture-HTML.
List<ProductLookupResult> parsePacsonSearchHtml(String html, String requestedSku) {
  final doc = parseHtmlDocument(html);
  final results = <ProductLookupResult>[];
  final discountLine = parsePacsonDiscountPriceLine(doc);

  String? pageTitle;
  final h1Name = doc.querySelector('.product-page__title__product_name');
  if (h1Name != null) {
    pageTitle = h1Name.text.trim();
  }

  for (final el in doc.querySelectorAll('variant-data')) {
    final itemNo = el.attributes['data-item-no']?.trim();
    final optional = el.attributes['data-optional-article-number']?.trim();
    if (itemNo == null) continue;
    if (!skuMatches(itemNo, requestedSku) &&
        (optional == null || !skuMatches(optional, requestedSku))) {
      continue;
    }

    final description = el.attributes['data-article-description']?.trim();
    final path = el.attributes['data-article-url'] ??
        el.attributes['data-href'];
    if (path == null || path.isEmpty) continue;

    final url = path.startsWith('http') ? path : '$_pacsonBase$path';
    final ppp = parsePacsonUnitCodes(
      el.attributes['data-article-unitcodes'],
    );
    final priceInfo = parsePacsonVariantPriceAttributes(
      dataArticlePrice: el.attributes['data-article-price'],
      discountPriceLine: discountLine,
    );

    var name = pageTitle ?? '';
    if (description != null && description.isNotEmpty) {
      name = name.isEmpty ? description : '$name — $description';
    }
    if (name.isEmpty) name = 'Pacson $itemNo';

    results.add(
      ProductLookupResult(
        sku: itemNo,
        name: name,
        productUrl: url,
        piecesPerPallet: ppp,
        unitPriceExVat: priceInfo.price,
        priceUnitLabel: priceInfo.unitLabel,
        unitHint: ppp != null ? InventoryUnit.pallet : InventoryUnit.piece,
      ),
    );
  }

  if (results.isNotEmpty) {
    return _dedupePacson(results);
  }

  for (final el in doc.querySelectorAll('buy-button')) {
    final itemNo = el.attributes['data-item-no']?.trim();
    if (itemNo == null || !skuMatches(itemNo, requestedSku)) continue;
    final path = el.attributes['data-href'];
    if (path == null) continue;
    final url = path.startsWith('http') ? path : '$_pacsonBase$path';
    results.add(
      ProductLookupResult(
        sku: itemNo,
        name: pageTitle ?? 'Pacson $itemNo',
        productUrl: url,
      ),
    );
  }

  return _dedupePacson(results);
}

const _pacsonBase = 'https://pacson.se';

List<ProductLookupResult> _dedupePacson(List<ProductLookupResult> list) {
  final seen = <String>{};
  return list.where((r) => seen.add(normalizeSkuKey(r.sku))).toList();
}
