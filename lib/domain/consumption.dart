class ConsumptionSample {
  const ConsumptionSample({
    required this.at,
    required this.quantity,
  });

  final DateTime at;
  final double quantity;
}

/// Estimated consumption per week from completed inventory counts over time.
/// Increases between counts are treated as deliveries and skipped.
double? consumptionPerWeek(List<ConsumptionSample> samples) {
  if (samples.length < 2) return null;
  final sorted = [...samples]..sort((a, b) => a.at.compareTo(b.at));
  final usages = <double>[];
  final weeks = <double>[];
  for (var i = 1; i < sorted.length; i++) {
    final prev = sorted[i - 1];
    final next = sorted[i];
    final deltaDays = next.at.difference(prev.at).inDays;
    if (deltaDays <= 0) continue;
    final drop = prev.quantity - next.quantity;
    if (drop <= 0) continue;
    usages.add(drop);
    weeks.add(deltaDays / 7);
  }
  if (usages.isEmpty) return null;
  var totalUsage = 0.0;
  var totalWeeks = 0.0;
  for (var i = 0; i < usages.length; i++) {
    totalUsage += usages[i];
    totalWeeks += weeks[i];
  }
  if (totalWeeks <= 0) return null;
  return totalUsage / totalWeeks;
}

int? weeksOfCover({
  required double? consumptionPerWeek,
  required double currentQuantity,
}) {
  if (consumptionPerWeek == null || consumptionPerWeek <= 0) return null;
  if (currentQuantity <= 0) return 0;
  return (currentQuantity / consumptionPerWeek).floor();
}
