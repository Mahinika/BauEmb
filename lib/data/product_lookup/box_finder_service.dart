import '../../domain/box_dimensions.dart';
import '../../domain/box_finder.dart';
import '../../domain/product_lookup_result.dart';
import 'lookup_http_client.dart';
import 'pacson_box_catalog.dart';
import 'rajapack_box_search.dart';

class BoxFinderService {
  BoxFinderService({LookupHttpClient? http}) : _http = http ?? LookupHttpClient() {
    _rajapack = RajapackBoxSearch(_http);
    _pacson = PacsonBoxCatalog(_http);
  }

  factory BoxFinderService.shared() => BoxFinderService();

  final LookupHttpClient _http;
  late final RajapackBoxSearch _rajapack;
  late final PacsonBoxCatalog _pacson;

  Future<BoxFinderSearchResult> search(String dimensionQuery) async {
    final requested = parseDimensionQuery(dimensionQuery);
    if (requested == null) {
      throw ProductLookupException('Ogiltigt måttformat');
    }

    final rajapack = await _searchRajapack(requested);
    final pacson = await _searchPacson(requested);

    return BoxFinderSearchResult(
      requested: requested,
      rajapack: rajapack,
      pacson: pacson,
    );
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
