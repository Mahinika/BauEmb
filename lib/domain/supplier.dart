enum Supplier {
  rajapack,
  pacson;

  static Supplier? tryParse(String value) {
    final normalized = value.trim().toLowerCase();
    return switch (normalized) {
      'rajapack' || 'raja' => Supplier.rajapack,
      'pacson' => Supplier.pacson,
      _ => null,
    };
  }

  String get storageKey => name;

  String get labelSv => switch (this) {
        Supplier.rajapack => 'Rajapack',
        Supplier.pacson => 'Pacson',
      };
}
