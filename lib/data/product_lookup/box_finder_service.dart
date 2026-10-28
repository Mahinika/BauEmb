import '../../domain/box_dimensions.dart';
import '../../domain/box_finder.dart';
import '../../domain/product_lookup_result.dart';
import 'html_parse_utils.dart';
import 'lookup_http_client.dart';
import 'pacson_box_catalog.dart';
import 'rajapack_box_search.dart';
import 'rajapack_lookup.dart';

class BoxFinderService {
  BoxFinderService({LookupHttpClient? http}) : _http = http ?? LookupHttpClient() {
    _rajapack = RajapackBoxSearch(_http);
    _pacson = PacsonBoxCatalog(_http);
    _rajapackLookup = RajapackLookup(_http);
  }

  factory BoxFinderService.shared() => BoxFinderService();

  final LookupHttpClient _http;
  late final RajapackBoxSearch _rajapack;
  late final PacsonBoxCatalog _pacson;
  late final RajapackLookup _rajapackLookup;

  Future<BoxFinderSearchResult> search(String dimensionQuery) async {
    final requested = parseDimensionQuery(dimensionQuery);
    if (requested == null) {
      throw ProductLookupException('Ogiltigt måttformat');
    }

    var rajapack = await _searchRajapack(requested);
    var pacson = await _searchPacson(requested);
    rajapack = await _withRajapackPrices(rajapack);
    pacson = await _withPacsonPrices(pacson);

    return BoxFinderSearchResult(
      requested: requested,
      rajapack: rajapack,
      pacson: pacson,
    );
  }

  Future<BoxFinderSupplierResult> _withRajapackPrices(
    BoxFinderSupplierResult result,
  ) async {
    if (result.candidates.isEmpty) return result;
    final prices = await _rajapackLookup.lookupPricesBySkus(
      result.candidates.map((c) => c.sku),
    );
    final enriched = result.candidates
        .map((c) {
          final hit = prices[normalizeSkuKey(c.sku)];
          if (hit == null) return c;
          return c.copyWithPrice(
            unitPriceExVat: hit.unitPriceExVat,
            priceUnitLabel: hit.priceUnitLabel,
          );
        })
        .toList();
    return BoxFinderSupplierResult(
      candidates: enriched,
      error: result.error,
    );
  }

  Future<BoxFinderSupplierResult> _withPacsonPrices(
    BoxFinderSupplierResult result,
  ) async {
    return result;
  }

  Future<BoxFinderSupplierResult> _searchRajapack(
    BoxDimensions requested,
  ) async {
    try {
      final candidates = await _rajapack.searchByDimensions(requested);
      return BoxFinderSupplierResult(candidates: candidates.take(5).toList());
    } on ProductLookupException catch (e) {
      return BoxFinderSupplierResult(candidates: [], error: e.message);
    } on ProductLookupHttpException catch (e) {
      return BoxFinderSupplierResult(
        candidates: [],
        error: 'Rajapack: ${e.message}',
      );
    }
  }

  Future<BoxFinderSupplierResult> _searchPacson(
    BoxDimensions requested,
  ) async {
    try {
      final candidates = await _pacson.searchByDimensions(requested);
      return BoxFinderSupplierResult(candidates: candidates.take(5).toList());
    } on ProductLookupException catch (e) {
      return BoxFinderSupplierResult(candidates: [], error: e.message);
    } on ProductLookupHttpException catch (e) {
      return BoxFinderSupplierResult(
        candidates: [],
        error: 'Pacson: ${e.message}',
      );
    }
  }

  void dispose() => _http.close();
}
