import '../../domain/inventory_unit.dart';
import '../../domain/product_lookup_result.dart';
import '../../domain/supplier.dart';
import 'html_parse_utils.dart';
import 'lookup_http_client.dart';

/// Fyller i [ProductLookupResult.piecesPerPallet] från produktsida om det saknas.
Future<ProductLookupResult> enrichPiecesPerPallet(
  Supplier supplier,
  LookupHttpClient http,
  ProductLookupResult result,
) async {
  if (result.piecesPerPallet != null) return result;
  if (result.productUrl.isEmpty) return result;
  try {
    final html = await http.getBody(Uri.parse(result.productUrl));
    if (htmlLooksLikeBotBlock(html)) return result;
    final ppp = switch (supplier) {
      Supplier.rajapack => parsePiecesPerPalletFromRajapackHtml(html),
      Supplier.pacson => parsePiecesPerPalletFromPacsonHtml(html, result.sku),
    };
    if (ppp == null) return result;
    return ProductLookupResult(
      sku: result.sku,
      name: result.name,
      productUrl: result.productUrl,
      piecesPerPallet: ppp,
      unitPriceExVat: result.unitPriceExVat,
      priceUnitLabel: result.priceUnitLabel,
      unitHint: InventoryUnit.pallet,
      warnings: result.warnings,
    );
  } catch (_) {
    return result;
  }
}

/// Läser kända Algolia-textfält innan produktsida hämtas.
int? piecesPerPalletFromRajapackAlgoliaHit(Map<String, dynamic> hit) {
  for (final key in [
    'PackagingLineLegacy',
    'PackagingLine',
    'SalesUnit',
    'PackagingDescription',
  ]) {
    final raw = hit[key];
    if (raw == null) continue;
    final ppp = parsePiecesPerPalletFromText(raw.toString());
    if (ppp != null) return ppp;
  }
  return null;
}

int? parsePiecesPerPalletFromRajapackHtml(String html) {
  final fromDom = _rajapackDomPiecesPerPallet(html);
  if (fromDom != null) return fromDom;
  return parsePiecesPerPalletFromText(html);
}

int? parsePiecesPerPalletFromPacsonHtml(String html, String sku) {
  final doc = parseHtmlDocument(html);
  for (final el in doc.querySelectorAll('variant-data')) {
    final itemNo = el.attributes['data-item-no']?.trim();
    if (itemNo != null && !skuMatches(itemNo, sku)) continue;
    final ppp = parsePacsonUnitCodes(
      el.attributes['data-article-unitcodes'],
    );
    if (ppp != null) return ppp;
  }
  for (final el in doc.querySelectorAll('variant-data')) {
    final ppp = parsePacsonUnitCodes(
      el.attributes['data-article-unitcodes'],
    );
    if (ppp != null) return ppp;
  }
  return parsePiecesPerPalletFromText(html);
}

int? _rajapackDomPiecesPerPallet(String html) {
  final doc = parseHtmlDocument(html);
  for (final el in doc.querySelectorAll(
    '[class*="packaging"], [class*="Packaging"], .Product-packaging',
  )) {
    final ppp = parsePiecesPerPalletFromText(el.text);
    if (ppp != null) return ppp;
  }
  for (final el in doc.querySelectorAll('li, span, p, td')) {
    final text = el.text.trim();
    if (text.length > 80) continue;
    if (!text.toLowerCase().contains('pall')) continue;
    final ppp = parsePiecesPerPalletFromText(text);
    if (ppp != null) return ppp;
  }
  return null;
}

ProductLookupResult? pickLookupResult(
  ProductLookupResponse response,
  String requestedSku,
) {
  if (response.candidates.isEmpty) return null;
  for (final c in response.candidates) {
    if (skuMatches(c.sku, requestedSku)) return c;
  }
  return response.candidates.first;
}
