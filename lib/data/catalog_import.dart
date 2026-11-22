import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/article_limits.dart';
import '../domain/inventory_unit.dart';
import '../domain/supplier.dart';
import 'database/database.dart';

const _uuid = Uuid();

class CatalogImportRow {
  CatalogImportRow({
    required this.supplier,
    required this.sku,
    required this.name,
    this.productUrl,
    required this.unit,
    this.piecesPerPallet,
    this.unitPriceExVat,
    this.priceUnitLabel,
    required this.targetQuantity,
    this.sortOrder = 0,
    this.notes,
    this.id,
  });

  final String? id;
  final Supplier supplier;
  final String sku;
  final String name;
  final String? productUrl;
  final InventoryUnit unit;
  final int? piecesPerPallet;
  final double? unitPriceExVat;
  final String? priceUnitLabel;
  final double targetQuantity;
  final int sortOrder;
  final String? notes;

  ArticlesCompanion toCompanion({String? existingId}) {
    return ArticlesCompanion.insert(
      id: existingId ?? id ?? _uuid.v4(),
      supplier: supplier.storageKey,
      sku: sku.trim(),
      name: name.trim(),
      productUrl: Value(productUrl?.trim().isEmpty ?? true ? null : productUrl!.trim()),
      unit: unit.storageKey,
      piecesPerPallet: Value(piecesPerPallet),
      unitPriceExVat: Value(unitPriceExVat),
      priceUnitLabel: Value(
        priceUnitLabel?.trim().isEmpty ?? true ? null : priceUnitLabel?.trim(),
      ),
      targetQuantity: targetQuantity,
      sortOrder: Value(sortOrder),
      notes: Value(notes?.trim().isEmpty ?? true ? null : notes?.trim()),
    );
  }
}

class CatalogImportResult {
  CatalogImportResult({
    required this.rows,
    required this.errors,
  });

  final List<CatalogImportRow> rows;
  final List<String> errors;

  bool get ok => errors.isEmpty && rows.isNotEmpty;
}

CatalogImportResult parseCatalogJson(String source) {
  final errors = <String>[];
  dynamic decoded;
  try {
    decoded = jsonDecode(source);
  } catch (e) {
    return CatalogImportResult(rows: [], errors: ['Ogiltig JSON: $e']);
  }

  List<dynamic> list;
  if (decoded is List) {
    list = decoded;
  } else if (decoded is Map && decoded['articles'] is List) {
    list = decoded['articles'] as List;
  } else {
    return CatalogImportResult(
      rows: [],
      errors: ['JSON måste vara en lista eller {"articles": [...]}'],
    );
  }

  final rows = <CatalogImportRow>[];
  for (var i = 0; i < list.length; i++) {
    final item = list[i];
    if (item is! Map) {
      errors.add('Rad ${i + 1}: förväntade ett objekt');
      continue;
    }
    final map = item.map((k, v) => MapEntry(k.toString(), v));
    final row = _rowFromMap(map, lineLabel: 'Rad ${i + 1}');
    if (row.row != null) {
      rows.add(row.row!);
    } else if (row.error != null) {
      errors.add(row.error!);
    }
  }
  return CatalogImportResult(rows: rows, errors: errors);
}

CatalogImportResult parseCatalogCsv(String source) {
  final errors = <String>[];
  // Excel writes a UTF-8 BOM. Left in place it becomes part of the first header
  // name, that column is then invisible and every row fails validation.
  final cleaned = source.startsWith('\uFEFF') ? source.substring(1) : source;
  if (cleaned.trim().isEmpty) {
    return CatalogImportResult(rows: [], errors: ['Tom CSV-fil']);
  }

  final firstBreak = cleaned.indexOf('\n');
  final headerLine =
      firstBreak >= 0 ? cleaned.substring(0, firstBreak) : cleaned;
  final delimiter = headerLine.contains(';') ? ';' : ',';

  final records = _parseCsvRecords(cleaned, delimiter);
  if (records.isEmpty) {
    return CatalogImportResult(rows: [], errors: ['Tom CSV-fil']);
  }

  final header = records.first.map((h) => h.trim().toLowerCase()).toList();

  int col(String name, {List<String> aliases = const []}) {
    final names = [name, ...aliases];
    for (final n in names) {
      final idx = header.indexOf(n);
      if (idx >= 0) return idx;
    }
    return -1;
  }

  final supplierIdx = col('supplier', aliases: ['leverantör', 'leverantor']);
  final skuIdx = col('sku', aliases: ['artikelnr', 'artikel']);
  final nameIdx = col('name', aliases: ['namn']);
  if (supplierIdx < 0 || skuIdx < 0 || nameIdx < 0) {
    return CatalogImportResult(
      rows: [],
      errors: [
        'CSV måste ha kolumner supplier/leverantör, sku/artikelnr och name/namn',
      ],
    );
  }

  final urlIdx = col('producturl', aliases: ['url', 'länk', 'lank']);
  final unitIdx = col('unit', aliases: ['enhet']);
  final pppIdx = col('piecesperpallet', aliases: ['styckperpall', 'st_per_pall']);
  final priceIdx = col('unitpriceexvat', aliases: ['pris', 'price']);
  final priceUnitIdx = col('priceunitlabel', aliases: ['prisenhet', 'priceunit']);
  final targetIdx = col('targetquantity', aliases: ['mål', 'mal', 'target']);
  final sortIdx = col('sortorder', aliases: ['sortering']);
  final notesIdx = col('notes', aliases: ['anteckning', 'anteckningar']);

  final rows = <CatalogImportRow>[];
  for (var i = 1; i < records.length; i++) {
    final cells = records[i];
    if (cells.every((c) => c.trim().isEmpty)) continue;
    String cell(int idx) =>
        idx >= 0 && idx < cells.length ? cells[idx].trim() : '';

    final map = <String, dynamic>{
      'supplier': cell(supplierIdx),
      'sku': cell(skuIdx),
      'name': cell(nameIdx),
      if (urlIdx >= 0) 'productUrl': cell(urlIdx),
      if (unitIdx >= 0) 'unit': cell(unitIdx),
      if (pppIdx >= 0) 'piecesPerPallet': cell(pppIdx),
      if (priceIdx >= 0) 'unitPriceExVat': cell(priceIdx),
      if (priceUnitIdx >= 0) 'priceUnitLabel': cell(priceUnitIdx),
      if (targetIdx >= 0) 'targetQuantity': cell(targetIdx),
      if (sortIdx >= 0) 'sortOrder': cell(sortIdx),
      if (notesIdx >= 0) 'notes': cell(notesIdx),
    };
    final row = _rowFromMap(map, lineLabel: 'CSV rad ${i + 1}');
    if (row.row != null) {
      rows.add(row.row!);
    } else if (row.error != null) {
      errors.add(row.error!);
    }
  }
  return CatalogImportResult(rows: rows, errors: errors);
}

/// Minimal RFC 4180 reader: handles quoted fields, `""` escapes, embedded
/// newlines and CRLF, which a line-by-line split cannot.
List<List<String>> _parseCsvRecords(String source, String delimiter) {
  final records = <List<String>>[];
  var row = <String>[];
  final buffer = StringBuffer();
  var inQuotes = false;
  for (var i = 0; i < source.length; i++) {
    final c = source[i];
    if (inQuotes) {
      if (c == '"') {
        if (i + 1 < source.length && source[i + 1] == '"') {
          buffer.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        buffer.write(c);
      }
      continue;
    }
    if (c == '"') {
      inQuotes = true;
      continue;
    }
    if (c == '\r') continue;
    if (c == '\n') {
      row.add(buffer.toString());
      buffer.clear();
      records.add(row);
      row = <String>[];
      continue;
    }
    if (c == delimiter) {
      row.add(buffer.toString());
      buffer.clear();
      continue;
    }
    buffer.write(c);
  }
  if (buffer.isNotEmpty || row.isNotEmpty) {
    row.add(buffer.toString());
    records.add(row);
  }
  return records;
}

({CatalogImportRow? row, String? error}) _rowFromMap(
  Map<String, dynamic> map, {
  required String lineLabel,
}) {
  final supplierRaw = map['supplier']?.toString() ?? '';
  final supplier = Supplier.tryParse(supplierRaw);
  if (supplier == null) {
    return (row: null, error: '$lineLabel: okänd leverantör "$supplierRaw"');
  }

  final sku = map['sku']?.toString().trim() ?? '';
  final name = map['name']?.toString().trim() ?? '';
  if (sku.isEmpty || name.isEmpty) {
    return (row: null, error: '$lineLabel: sku och name krävs');
  }
  // The same bounds firestore.rules enforces; a row that breaks them would be
  // accepted locally and rejected on every sync.
  final skuError = validateArticleSku(sku);
  if (skuError != null) return (row: null, error: '$lineLabel: $skuError');
  final nameError = validateArticleName(name);
  if (nameError != null) return (row: null, error: '$lineLabel: $nameError');
  final urlError = validateProductUrl(map['productUrl']?.toString());
  if (urlError != null) return (row: null, error: '$lineLabel: $urlError');
  final notesError = validateNotes(map['notes']?.toString());
  if (notesError != null) return (row: null, error: '$lineLabel: $notesError');
  final labelError = validatePriceUnitLabel(map['priceUnitLabel']?.toString());
  if (labelError != null) return (row: null, error: '$lineLabel: $labelError');

  final unitRaw = map['unit']?.toString() ?? 'piece';
  final unit = InventoryUnit.tryParse(unitRaw);
  if (unit == null) {
    return (row: null, error: '$lineLabel: okänd enhet "$unitRaw"');
  }

  final target = _parseDouble(map['targetQuantity']);
  if (target == null) {
    return (row: null, error: '$lineLabel: targetQuantity/mål saknas eller ogiltigt');
  }
  final targetError = validateTargetQuantity(target);
  if (targetError != null) {
    return (row: null, error: '$lineLabel: $targetError');
  }

  int? ppp;
  final pppRaw = map['piecesPerPallet'];
  if (pppRaw != null && pppRaw.toString().trim().isNotEmpty) {
    ppp = int.tryParse(pppRaw.toString().trim());
    if (ppp == null || ppp <= 0) {
      return (
        row: null,
        error: '$lineLabel: piecesPerPallet måste vara positivt heltal',
      );
    }
    final pppError = validatePiecesPerPallet(ppp);
    if (pppError != null) return (row: null, error: '$lineLabel: $pppError');
  }

  final sortOrder = int.tryParse(map['sortOrder']?.toString() ?? '') ?? 0;
  final sortError = validateSortOrder(sortOrder);
  if (sortError != null) return (row: null, error: '$lineLabel: $sortError');

  double? unitPrice;
  final priceRaw = map['unitPriceExVat'] ?? map['pris'];
  if (priceRaw != null && priceRaw.toString().trim().isNotEmpty) {
    unitPrice = _parseDouble(priceRaw);
    if (unitPrice == null || unitPrice < 0) {
      return (
        row: null,
        error: '$lineLabel: pris/unitPriceExVat ogiltigt',
      );
    }
    final priceError = validateUnitPrice(unitPrice);
    if (priceError != null) return (row: null, error: '$lineLabel: $priceError');
  }

  final priceUnitLabel = map['priceUnitLabel']?.toString().trim();

  return (
    row: CatalogImportRow(
      id: map['id']?.toString(),
      supplier: supplier,
      sku: sku,
      name: name,
      productUrl: map['productUrl']?.toString(),
      unit: unit,
      piecesPerPallet: ppp,
      unitPriceExVat: unitPrice,
      priceUnitLabel: priceUnitLabel?.isEmpty ?? true ? null : priceUnitLabel,
      targetQuantity: target,
      sortOrder: sortOrder,
      notes: map['notes']?.toString(),
    ),
    error: null,
  );
}

double? _parseDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().replaceAll(',', '.'));
}
