import 'inventory_unit.dart';

/// Resultat från hämtning av styck per pall för en befintlig artikel.
class ArticleLookupPatch {
  const ArticleLookupPatch({
    required this.piecesPerPallet,
    this.unitHint,
  });

  final int piecesPerPallet;
  final InventoryUnit? unitHint;
}
