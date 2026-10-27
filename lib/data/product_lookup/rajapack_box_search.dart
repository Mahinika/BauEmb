import 'package:html/dom.dart';

import '../../domain/box_dimensions.dart';
import '../../domain/box_finder.dart';
import '../../domain/product_lookup_result.dart';
import '../../domain/supplier.dart';
import 'html_parse_utils.dart';
import 'lookup_http_client.dart';

const _dimSearchBase =
    'https://www.rajapack.se/INTERSHOP/web/WFS/RAJA-SE-Site/sv_SE/-/SEK/DimSearch-StartBox';

class RajapackBoxSearch {
  RajapackBoxSearch(this._http);

  final LookupHttpClient _http;

  Future<List<BoxFinderCandidate>> searchByDimensions(
    BoxDimensions dimensions,
  ) async {
    final uri = Uri.parse(_dimSearchBase).replace(
      queryParameters: {
        'pdct_BX_Lo': '${dimensions.lengthMm}',
        'pdct_BX_La': '${dimensions.widthMm}',
        'pdct_BX_Ha': '${dimensions.heightMm}',
      },
    );
    final html = await _http.getBody(uri);
    if (htmlLooksLikeBotBlock(html)) {
      throw ProductLookupException(
        'Rajapack blockerade automatisk hämtning',
      );
    }
    final raw = parseRajapackDimSearchHtml(html);
    return rankBoxCandidates(
      requested: dimensions,
      items: raw,
      limit: 12,
    );
  }
}

/// Parsar resultatsidan från Boxselector (exakt + nästan-match).
List<BoxFinderCandidate> parseRajapackDimSearchHtml(String html) {
  final doc = parseHtmlDocument(html);
  final results = <BoxFinderCandidate>[];

  void addFromSection(String selector, {required bool exactSection}) {
    final section = doc.querySelector(selector);
    if (section == null) return;
    for (final article in section.querySelectorAll('article.Product-wrapper')) {
      final hit = _cardToCandidate(article, exactSection: exactSection);
      if (hit != null) results.add(hit);
    }
  }

  addFromSection('.Search-hits.js-cards-results', exactSection: true);
  addFromSection(
    '.Search-hits.js-bs-product-cards-list',
    exactSection: false,
  );

  if (results.isEmpty) {
    for (final article in doc.querySelectorAll('article.Product-wrapper')) {
      final hit = _cardToCandidate(article, exactSection: false);
      if (hit != null) results.add(hit);
    }
  }

  return results;
}

BoxFinderCandidate? _cardToCandidate(
  Element article,
  {required bool exactSection}
) {
  final sku = article.attributes['data-sku']?.trim();
  if (sku == null || sku.isEmpty) return null;

  final link = article.querySelector('a.Product-link') ??
      article.querySelector('a[href*="rajapack.se"]');
  final href = link?.attributes['href']?.trim();
  final title = link?.attributes['title']?.trim() ??
      link?.text.trim() ??
      '';
  if (href == null || href.isEmpty || title.isEmpty) return null;

  final url = href.startsWith('http')
      ? href
      : 'https://www.rajapack.se$href';

  final dims = parseDimensionsFromText(title);
  if (dims == null) return null;

  final name = title.contains(sku)
      ? title
      : '$sku $title';

  return BoxFinderCandidate(
    supplier: Supplier.rajapack,
    sku: sku,
    name: name,
    productUrl: url,
    dimensions: dims,
    fits: exactSection,
    score: exactSection ? 0 : 1,
  );
}
