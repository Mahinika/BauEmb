/// Resultat från hämtning av listpris för en befintlig artikel.
class ArticlePricePatch {
  const ArticlePricePatch({
    required this.unitPriceExVat,
    this.priceUnitLabel,
  });

  final double unitPriceExVat;
  final String? priceUnitLabel;
}
