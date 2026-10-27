import 'package:html/dom.dart';

import '../../domain/box_dimensions.dart';
import '../../domain/box_finder.dart';
import '../../domain/product_lookup_result.dart';
import '../../domain/supplier.dart';
import 'html_parse_utils.dart';
import 'lookup_http_client.dart';

const _pacsonBase = 'https://pacson.se';

/// Wellåds-underkategorier med listvy (paginerad).
const _categoryPaths = [
  '/sortiment/emballage-och-forpackningar/wellador-kartonger/slitslador',
  '/sortiment/emballage-och-forpackningar/wellador-kartonger/e-handelslador',
  '/sortiment/emballage-och-forpackningar/wellador-kartonger/stansade-lador',
  '/sortiment/emballage-och-forpackningar/wellador-kartonger/flyttlador',
];

const _maxPagesPerCategory = 5;

class PacsonBoxCatalog {
  PacsonBoxCatalog(this._http);

  final LookupHttpClient _http;
  List<BoxFinderCandidate>? _cache;

  Future<List<BoxFinderCandidate>> searchByDimensions(
    BoxDimensions dimensions,
  ) async {
    final index = await _loadIndex();
    return rankBoxCandidates(
      requested: dimensions,
      items: index,
      limit: 12,
    );
  }

  Future<List<BoxFinderCandidate>> _loadIndex() async {
    if (_cache != null) return _cache!;
    final all = <BoxFinderCandidate>[];
    final seen = <String>{};

    for (final path in _categoryPaths) {
      try {
        final items = await _fetchCategory(path);
        for (final item in items) {
          final key = normalizeSkuKey(item.sku);
          if (seen.add(key)) all.add(item);
        }
      } catch (_) {
        // En kategori får inte stoppa de andra.
      }
    }

    if (all.isEmpty) {
      throw ProductLookupException(
        'Kunde inte läsa Pacsons wellådslistor',
      );
    }
    _cache = all;
    return all;
  }

  Future<List<BoxFinderCandidate>> _fetchCategory(String path) async {
    final results = <BoxFinderCandidate>[];
    for (var page = 1; page <= _maxPagesPerCategory; page++) {
      final uri = Uri.parse('$_pacsonBase$path').replace(
        queryParameters: page == 1 ? null : {'page': '$page'},
      );
      final html = await _http.getBody(uri);
      if (htmlLooksLikeBotBlock(html)) {
        throw ProductLookupException(
          'Pacson blockerade automatisk hämtning',
        );
      }
      final pageItems = parsePacsonBoxListHtml(html);
      if (pageItems.isEmpty) break;
      results.addAll(pageItems);
      if (!_hasNextPage(html, page)) break;
    }
    return results;
  }
}

bool _hasNextPage(String html, int currentPage) {
  final next = RegExp('page=${currentPage + 1}');
  return next.hasMatch(html);
}

/// Listkort på t.ex. slitslådor (`li.mypage-product-list`).
List<BoxFinderCandidate> parsePacsonBoxListHtml(String html) {
  final doc = parseHtmlDocument(html);
  final results = <BoxFinderCandidate>[];

  for (final row in doc.querySelectorAll('li.mypage-product-list')) {
    final hit = _parsePacsonListRow(row);
    if (hit != null) results.add(hit);
  }

  return results;
}

BoxFinderCandidate? _parsePacsonListRow(Element row) {
  final buyButton = row.querySelector('buy-button');
  var sku = buyButton?.attributes['data-article-number']?.trim();
  if (sku == null || sku.isEmpty) {
    sku = _firstArticleNumber(row);
  }
  if (sku == null || sku.isEmpty) return null;

  final nameBlock = row.querySelector('.product__name');
  final productLine =
      nameBlock?.querySelector('.product__name__productname')?.text.trim();
  final variantLine = nameBlock?.querySelector('p')?.text.trim();

  var name = '';
  if (productLine != null && productLine.isNotEmpty) {
    name = productLine;
    if (variantLine != null && variantLine.isNotEmpty) {
      name = '$name — $variantLine';
    }
  } else if (variantLine != null && variantLine.isNotEmpty) {
    name = variantLine;
  } else {
    name = 'Pacson $sku';
  }

  final href = buyButton?.attributes['data-href']?.trim() ??
      row.querySelector('.product__name__container a')?.attributes['href'] ??
      row.querySelector('a.product__image-link')?.attributes['href'];
  if (href == null || href.isEmpty) return null;
  final url = href.startsWith('http') ? href : '$_pacsonBase$href';

  final dims = parseDimensionsFromText(variantLine ?? '') ??
      parseDimensionsFromText(name) ??
      parseDimensionsFromText(href);
  if (dims == null) return null;

  return BoxFinderCandidate(
    supplier: Supplier.pacson,
    sku: sku,
    name: name,
    productUrl: url,
    dimensions: dims,
    fits: false,
    score: 0,
  );
}

String? _firstArticleNumber(Element row) {
  for (final span in row.querySelectorAll('.grid-article-tags span')) {
    final text = _visibleText(span);
    final m = RegExp(
      r'Artikelnummer:\s*(\S+)',
      caseSensitive: false,
    ).firstMatch(text);
    if (m != null) return m.group(1)!.trim();
  }
  return null;
}

String _visibleText(Node node) {
  final buffer = StringBuffer();
  void walk(Node n) {
    if (n is Element &&
        (n.localName == 'script' || n.localName == 'style')) {
      return;
    }
    if (n is Text) {
      buffer.write(n.text);
    } else if (n is Element) {
      for (final child in n.nodes) {
        walk(child);
      }
    }
  }

  walk(node);
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}
