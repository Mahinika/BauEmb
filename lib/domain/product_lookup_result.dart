import 'inventory_unit.dart';

class ProductLookupResult {
  ProductLookupResult({
    required this.sku,
    required this.name,
    required this.productUrl,
    this.piecesPerPallet,
    this.unitPriceExVat,
    this.priceUnitLabel,
    this.unitHint,
    this.warnings = const [],
  });

  final String sku;
  final String name;
  final String productUrl;
  final int? piecesPerPallet;
  final double? unitPriceExVat;
  final String? priceUnitLabel;
  final InventoryUnit? unitHint;
  final List<String> warnings;
}

class ProductLookupResponse {
  ProductLookupResponse({required this.candidates});

  final List<ProductLookupResult> candidates;

  bool get isEmpty => candidates.isEmpty;
  bool get isSingle => candidates.length == 1;
}

class ProductLookupException implements Exception {
  ProductLookupException(this.message);

  final String message;

  @override
  String toString() => message;
}
