enum StockStatus {
  ok,
  under,
  over,
  unknown;

  static StockStatus fromDelta(double? delta) {
    if (delta == null) return StockStatus.unknown;
    if (delta == 0) return StockStatus.ok;
    if (delta < 0) return StockStatus.under;
    return StockStatus.over;
  }
}
