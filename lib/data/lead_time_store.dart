import 'dart:convert';

import '../domain/restock_forecast.dart';
import '../domain/supplier.dart';
import 'database/database.dart';

/// Leveranstider per leverantör, sparade i `syncMeta`.
///
/// Ligger lokalt: inga schemaändringar, ingen regeländring och inget som
/// behöver synkas mellan telefonerna.
class LeadTimeStore {
  LeadTimeStore(this.db);

  final AppDatabase db;

  Future<Map<Supplier, LeadTime>> load() async {
    final rows = await db.select(db.syncMeta).get();
    return leadTimesFromMeta({
      for (final row in rows) row.key: row.value,
    });
  }

  Future<void> save(Supplier supplier, LeadTime leadTime) {
    return db.setMeta(
      leadTimeStorageKey(supplier),
      jsonEncode(leadTimeToJson(leadTime)),
    );
  }

  /// Tillbaka till standardvärdena i `defaultLeadTimes`.
  Future<void> reset() async {
    for (final supplier in Supplier.values) {
      await save(supplier, defaultLeadTimes[supplier]!);
    }
  }
}
