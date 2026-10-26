enum InventoryUnit {
  piece,
  pallet;

  static InventoryUnit? tryParse(String value) {
    final normalized = value.trim().toLowerCase();
    return switch (normalized) {
      'piece' || 'st' || 'styck' || 'stycke' => InventoryUnit.piece,
      'pallet' || 'pall' || 'pallar' => InventoryUnit.pallet,
      _ => null,
    };
  }

  String get storageKey => name;

  String get labelSv => switch (this) {
        InventoryUnit.piece => 'styck',
        InventoryUnit.pallet => 'pall',
      };

  String get labelSvPlural => switch (this) {
        InventoryUnit.piece => 'styck',
        InventoryUnit.pallet => 'pall',
      };
}
