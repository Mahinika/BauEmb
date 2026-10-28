class OrderSuggestion {
  const OrderSuggestion({
    required this.quantityToOrder,
    required this.manual,
    required this.fromShortage,
  });

  final double quantityToOrder;
  final bool manual;
  final bool fromShortage;
}

/// Null när artikeln inte ska beställas.
///
/// Automatiskt: mål minus senaste räkning när räkningen är under mål.
/// Manuellt utan brist: hela målet.
OrderSuggestion? suggestOrder({
  required double targetQuantity,
  required double? countedQuantity,
  required bool manualOrder,
  DateTime? orderedAt,
}) {
  if (orderedAt != null) return null;

  final shortage = countedQuantity != null && countedQuantity < targetQuantity
      ? targetQuantity - countedQuantity
      : null;

  if (shortage != null && shortage > 0) {
    return OrderSuggestion(
      quantityToOrder: shortage,
      manual: manualOrder,
      fromShortage: true,
    );
  }

  if (manualOrder) {
    return OrderSuggestion(
      quantityToOrder: targetQuantity,
      manual: true,
      fromShortage: false,
    );
  }

  return null;
}

/// True när en avslutad räkning visar att lagret räcker och flaggan ska bort.
bool shouldClearManualOrder({
  required bool manualOrder,
  required double targetQuantity,
  required double? countedQuantity,
}) {
  if (!manualOrder || countedQuantity == null) return false;
  return countedQuantity >= targetQuantity;
}

bool shouldClearOrdered({
  required DateTime? orderedAt,
  required double targetQuantity,
  required double? countedQuantity,
}) {
  if (orderedAt == null || countedQuantity == null) return false;
  return countedQuantity >= targetQuantity;
}
