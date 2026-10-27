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
    final text = row.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    final skuMatch = RegExp(
      r'Artikelnummer:\s*(\S+)',
      caseSensitive: false,
    ).firstMatch(text);
    if (skuMatch == null) continue;
    final sku = skuMatch.group(1)!.trim();

    final link = row.querySelector('a[href*="/wellador-kartonger/"]') ??
        row.querySelector('a[href^="/sortiment/"]');
    final href = link?.attributes['href']?.trim();
    if (href == null || href.isEmpty) continue;
    final url = href.startsWith('http') ? href : '$_pacsonBase$href';

    final nameMatch = RegExp(
      r'Artikelnummer:\s*\S+\s+(.+?)\s+st\s*\(',
      caseSensitive: false,
    ).firstMatch(text);
    var name = nameMatch?.group(1)?.trim() ?? '';
    if (name.isEmpty) {
      name = link?.text.trim() ?? 'Pacson $sku';
    }

    final dims = parseDimensionsFromText(text) ?? parseDimensionsFromText(name);
    if (dims == null) continue;

    results.add(
      BoxFinderCandidate(
        supplier: Supplier.pacson,
        sku: sku,
        name: name,
        productUrl: url,
        dimensions: dims,
        fits: false,
        score: 0,
      ),
    );
  }

  return results;
}
