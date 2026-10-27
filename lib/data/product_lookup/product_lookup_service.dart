import '../../domain/product_lookup_result.dart';
import '../../domain/supplier.dart';
import 'lookup_http_client.dart';
import 'pacson_lookup.dart';
import 'product_lookup_enrich.dart' as enrich;
import 'rajapack_lookup.dart';

class ProductLookupService {
  ProductLookupService({LookupHttpClient? http}) : _http = http ?? LookupHttpClient() {
    _rajapack = RajapackLookup(_http);
    _pacson = PacsonLookup(_http);
  }

  factory ProductLookupService.shared() => ProductLookupService();

  final LookupHttpClient _http;
  late final RajapackLookup _rajapack;
  late final PacsonLookup _pacson;

  Future<ProductLookupResult> enrichPiecesPerPallet({
    required Supplier supplier,
    required ProductLookupResult result,
  }) {
    return enrich.enrichPiecesPerPallet(supplier, _http, result);
  }

  Future<ProductLookupResponse> lookup({
    required Supplier supplier,
    required String sku,
  }) async {
    try {
      return switch (supplier) {
        Supplier.rajapack => await _rajapack.lookup(sku),
        Supplier.pacson => await _pacson.lookup(sku),
      };
    } on ProductLookupHttpException catch (e) {
      throw ProductLookupException(
        'Nätverksfel: ${e.message}',
      );
    }
  }

  void dispose() => _http.close();
}
