// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $ArticlesTable extends Articles with TableInfo<$ArticlesTable, Article> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ArticlesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _supplierMeta = const VerificationMeta(
    'supplier',
  );
  @override
  late final GeneratedColumn<String> supplier = GeneratedColumn<String>(
    'supplier',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _skuMeta = const VerificationMeta('sku');
  @override
  late final GeneratedColumn<String> sku = GeneratedColumn<String>(
    'sku',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productUrlMeta = const VerificationMeta(
    'productUrl',
  );
  @override
  late final GeneratedColumn<String> productUrl = GeneratedColumn<String>(
    'product_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _piecesPerPalletMeta = const VerificationMeta(
    'piecesPerPallet',
  );
  @override
  late final GeneratedColumn<int> piecesPerPallet = GeneratedColumn<int>(
    'pieces_per_pallet',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetQuantityMeta = const VerificationMeta(
    'targetQuantity',
  );
  @override
  late final GeneratedColumn<double> targetQuantity = GeneratedColumn<double>(
    'target_quantity',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _manualOrderMeta = const VerificationMeta(
    'manualOrder',
  );
  @override
  late final GeneratedColumn<bool> manualOrder = GeneratedColumn<bool>(
    'manual_order',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("manual_order" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    supplier,
    sku,
    name,
    productUrl,
    unit,
    piecesPerPallet,
    targetQuantity,
    sortOrder,
    notes,
    manualOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'articles';
  @override
  VerificationContext validateIntegrity(
    Insertable<Article> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('supplier')) {
      context.handle(
        _supplierMeta,
        supplier.isAcceptableOrUnknown(data['supplier']!, _supplierMeta),
      );
    } else if (isInserting) {
      context.missing(_supplierMeta);
    }
    if (data.containsKey('sku')) {
      context.handle(
        _skuMeta,
        sku.isAcceptableOrUnknown(data['sku']!, _skuMeta),
      );
    } else if (isInserting) {
      context.missing(_skuMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('product_url')) {
      context.handle(
        _productUrlMeta,
        productUrl.isAcceptableOrUnknown(data['product_url']!, _productUrlMeta),
      );
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    } else if (isInserting) {
      context.missing(_unitMeta);
    }
    if (data.containsKey('pieces_per_pallet')) {
      context.handle(
        _piecesPerPalletMeta,
        piecesPerPallet.isAcceptableOrUnknown(
          data['pieces_per_pallet']!,
          _piecesPerPalletMeta,
        ),
      );
    }
    if (data.containsKey('target_quantity')) {
      context.handle(
        _targetQuantityMeta,
        targetQuantity.isAcceptableOrUnknown(
          data['target_quantity']!,
          _targetQuantityMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetQuantityMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('manual_order')) {
      context.handle(
        _manualOrderMeta,
        manualOrder.isAcceptableOrUnknown(
          data['manual_order']!,
          _manualOrderMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Article map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Article(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      supplier: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}supplier'],
      )!,
      sku: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sku'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      productUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_url'],
      ),
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      )!,
      piecesPerPallet: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pieces_per_pallet'],
      ),
      targetQuantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}target_quantity'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      manualOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}manual_order'],
      )!,
    );
  }

  @override
  $ArticlesTable createAlias(String alias) {
    return $ArticlesTable(attachedDatabase, alias);
  }
}

class Article extends DataClass implements Insertable<Article> {
  final String id;
  final String supplier;
  final String sku;
  final String name;
  final String? productUrl;
  final String unit;
  final int? piecesPerPallet;
  final double targetQuantity;
  final int sortOrder;
  final String? notes;
  final bool manualOrder;
  const Article({
    required this.id,
    required this.supplier,
    required this.sku,
    required this.name,
    this.productUrl,
    required this.unit,
    this.piecesPerPallet,
    required this.targetQuantity,
    required this.sortOrder,
    this.notes,
    required this.manualOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['supplier'] = Variable<String>(supplier);
    map['sku'] = Variable<String>(sku);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || productUrl != null) {
      map['product_url'] = Variable<String>(productUrl);
    }
    map['unit'] = Variable<String>(unit);
    if (!nullToAbsent || piecesPerPallet != null) {
      map['pieces_per_pallet'] = Variable<int>(piecesPerPallet);
    }
    map['target_quantity'] = Variable<double>(targetQuantity);
    map['sort_order'] = Variable<int>(sortOrder);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['manual_order'] = Variable<bool>(manualOrder);
    return map;
  }

  ArticlesCompanion toCompanion(bool nullToAbsent) {
    return ArticlesCompanion(
      id: Value(id),
      supplier: Value(supplier),
      sku: Value(sku),
      name: Value(name),
      productUrl: productUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(productUrl),
      unit: Value(unit),
      piecesPerPallet: piecesPerPallet == null && nullToAbsent
          ? const Value.absent()
          : Value(piecesPerPallet),
      targetQuantity: Value(targetQuantity),
      sortOrder: Value(sortOrder),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      manualOrder: Value(manualOrder),
    );
  }

  factory Article.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Article(
      id: serializer.fromJson<String>(json['id']),
      supplier: serializer.fromJson<String>(json['supplier']),
      sku: serializer.fromJson<String>(json['sku']),
      name: serializer.fromJson<String>(json['name']),
      productUrl: serializer.fromJson<String?>(json['productUrl']),
      unit: serializer.fromJson<String>(json['unit']),
      piecesPerPallet: serializer.fromJson<int?>(json['piecesPerPallet']),
      targetQuantity: serializer.fromJson<double>(json['targetQuantity']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      notes: serializer.fromJson<String?>(json['notes']),
      manualOrder: serializer.fromJson<bool>(json['manualOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'supplier': serializer.toJson<String>(supplier),
      'sku': serializer.toJson<String>(sku),
      'name': serializer.toJson<String>(name),
      'productUrl': serializer.toJson<String?>(productUrl),
      'unit': serializer.toJson<String>(unit),
      'piecesPerPallet': serializer.toJson<int?>(piecesPerPallet),
      'targetQuantity': serializer.toJson<double>(targetQuantity),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'notes': serializer.toJson<String?>(notes),
      'manualOrder': serializer.toJson<bool>(manualOrder),
    };
  }

  Article copyWith({
    String? id,
    String? supplier,
    String? sku,
    String? name,
    Value<String?> productUrl = const Value.absent(),
    String? unit,
    Value<int?> piecesPerPallet = const Value.absent(),
    double? targetQuantity,
    int? sortOrder,
    Value<String?> notes = const Value.absent(),
    bool? manualOrder,
  }) => Article(
    id: id ?? this.id,
    supplier: supplier ?? this.supplier,
    sku: sku ?? this.sku,
    name: name ?? this.name,
    productUrl: productUrl.present ? productUrl.value : this.productUrl,
    unit: unit ?? this.unit,
    piecesPerPallet: piecesPerPallet.present
        ? piecesPerPallet.value
        : this.piecesPerPallet,
    targetQuantity: targetQuantity ?? this.targetQuantity,
    sortOrder: sortOrder ?? this.sortOrder,
    notes: notes.present ? notes.value : this.notes,
    manualOrder: manualOrder ?? this.manualOrder,
  );
  Article copyWithCompanion(ArticlesCompanion data) {
    return Article(
      id: data.id.present ? data.id.value : this.id,
      supplier: data.supplier.present ? data.supplier.value : this.supplier,
      sku: data.sku.present ? data.sku.value : this.sku,
      name: data.name.present ? data.name.value : this.name,
      productUrl: data.productUrl.present
          ? data.productUrl.value
          : this.productUrl,
      unit: data.unit.present ? data.unit.value : this.unit,
      piecesPerPallet: data.piecesPerPallet.present
          ? data.piecesPerPallet.value
          : this.piecesPerPallet,
      targetQuantity: data.targetQuantity.present
          ? data.targetQuantity.value
          : this.targetQuantity,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      notes: data.notes.present ? data.notes.value : this.notes,
      manualOrder: data.manualOrder.present
          ? data.manualOrder.value
          : this.manualOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Article(')
          ..write('id: $id, ')
          ..write('supplier: $supplier, ')
          ..write('sku: $sku, ')
          ..write('name: $name, ')
          ..write('productUrl: $productUrl, ')
          ..write('unit: $unit, ')
          ..write('piecesPerPallet: $piecesPerPallet, ')
          ..write('targetQuantity: $targetQuantity, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('notes: $notes, ')
          ..write('manualOrder: $manualOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    supplier,
    sku,
    name,
    productUrl,
    unit,
    piecesPerPallet,
    targetQuantity,
    sortOrder,
    notes,
    manualOrder,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Article &&
          other.id == this.id &&
          other.supplier == this.supplier &&
          other.sku == this.sku &&
          other.name == this.name &&
          other.productUrl == this.productUrl &&
          other.unit == this.unit &&
          other.piecesPerPallet == this.piecesPerPallet &&
          other.targetQuantity == this.targetQuantity &&
          other.sortOrder == this.sortOrder &&
          other.notes == this.notes &&
          other.manualOrder == this.manualOrder);
}

class ArticlesCompanion extends UpdateCompanion<Article> {
  final Value<String> id;
  final Value<String> supplier;
  final Value<String> sku;
  final Value<String> name;
  final Value<String?> productUrl;
  final Value<String> unit;
  final Value<int?> piecesPerPallet;
  final Value<double> targetQuantity;
  final Value<int> sortOrder;
  final Value<String?> notes;
  final Value<bool> manualOrder;
  final Value<int> rowid;
  const ArticlesCompanion({
    this.id = const Value.absent(),
    this.supplier = const Value.absent(),
    this.sku = const Value.absent(),
    this.name = const Value.absent(),
    this.productUrl = const Value.absent(),
    this.unit = const Value.absent(),
    this.piecesPerPallet = const Value.absent(),
    this.targetQuantity = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.notes = const Value.absent(),
    this.manualOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ArticlesCompanion.insert({
    required String id,
    required String supplier,
    required String sku,
    required String name,
    this.productUrl = const Value.absent(),
    required String unit,
    this.piecesPerPallet = const Value.absent(),
    required double targetQuantity,
    this.sortOrder = const Value.absent(),
    this.notes = const Value.absent(),
    this.manualOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       supplier = Value(supplier),
       sku = Value(sku),
       name = Value(name),
       unit = Value(unit),
       targetQuantity = Value(targetQuantity);
  static Insertable<Article> custom({
    Expression<String>? id,
    Expression<String>? supplier,
    Expression<String>? sku,
    Expression<String>? name,
    Expression<String>? productUrl,
    Expression<String>? unit,
    Expression<int>? piecesPerPallet,
    Expression<double>? targetQuantity,
    Expression<int>? sortOrder,
    Expression<String>? notes,
    Expression<bool>? manualOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (supplier != null) 'supplier': supplier,
      if (sku != null) 'sku': sku,
      if (name != null) 'name': name,
      if (productUrl != null) 'product_url': productUrl,
      if (unit != null) 'unit': unit,
      if (piecesPerPallet != null) 'pieces_per_pallet': piecesPerPallet,
      if (targetQuantity != null) 'target_quantity': targetQuantity,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (notes != null) 'notes': notes,
      if (manualOrder != null) 'manual_order': manualOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ArticlesCompanion copyWith({
    Value<String>? id,
    Value<String>? supplier,
    Value<String>? sku,
    Value<String>? name,
    Value<String?>? productUrl,
    Value<String>? unit,
    Value<int?>? piecesPerPallet,
    Value<double>? targetQuantity,
    Value<int>? sortOrder,
    Value<String?>? notes,
    Value<bool>? manualOrder,
    Value<int>? rowid,
  }) {
    return ArticlesCompanion(
      id: id ?? this.id,
      supplier: supplier ?? this.supplier,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      productUrl: productUrl ?? this.productUrl,
      unit: unit ?? this.unit,
      piecesPerPallet: piecesPerPallet ?? this.piecesPerPallet,
      targetQuantity: targetQuantity ?? this.targetQuantity,
      sortOrder: sortOrder ?? this.sortOrder,
      notes: notes ?? this.notes,
      manualOrder: manualOrder ?? this.manualOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (supplier.present) {
      map['supplier'] = Variable<String>(supplier.value);
    }
    if (sku.present) {
      map['sku'] = Variable<String>(sku.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (productUrl.present) {
      map['product_url'] = Variable<String>(productUrl.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (piecesPerPallet.present) {
      map['pieces_per_pallet'] = Variable<int>(piecesPerPallet.value);
    }
    if (targetQuantity.present) {
      map['target_quantity'] = Variable<double>(targetQuantity.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (manualOrder.present) {
      map['manual_order'] = Variable<bool>(manualOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ArticlesCompanion(')
          ..write('id: $id, ')
          ..write('supplier: $supplier, ')
          ..write('sku: $sku, ')
          ..write('name: $name, ')
          ..write('productUrl: $productUrl, ')
          ..write('unit: $unit, ')
          ..write('piecesPerPallet: $piecesPerPallet, ')
          ..write('targetQuantity: $targetQuantity, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('notes: $notes, ')
          ..write('manualOrder: $manualOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $InventorySessionsTable extends InventorySessions
    with TableInfo<$InventorySessionsTable, InventorySession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InventorySessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, startedAt, completedAt, note];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'inventory_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<InventorySession> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InventorySession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InventorySession(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
    );
  }

  @override
  $InventorySessionsTable createAlias(String alias) {
    return $InventorySessionsTable(attachedDatabase, alias);
  }
}

class InventorySession extends DataClass
    implements Insertable<InventorySession> {
  final String id;
  final DateTime startedAt;
  final DateTime? completedAt;
  final String? note;
  const InventorySession({
    required this.id,
    required this.startedAt,
    this.completedAt,
    this.note,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    return map;
  }

  InventorySessionsCompanion toCompanion(bool nullToAbsent) {
    return InventorySessionsCompanion(
      id: Value(id),
      startedAt: Value(startedAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
    );
  }

  factory InventorySession.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InventorySession(
      id: serializer.fromJson<String>(json['id']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      note: serializer.fromJson<String?>(json['note']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'note': serializer.toJson<String?>(note),
    };
  }

  InventorySession copyWith({
    String? id,
    DateTime? startedAt,
    Value<DateTime?> completedAt = const Value.absent(),
    Value<String?> note = const Value.absent(),
  }) => InventorySession(
    id: id ?? this.id,
    startedAt: startedAt ?? this.startedAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    note: note.present ? note.value : this.note,
  );
  InventorySession copyWithCompanion(InventorySessionsCompanion data) {
    return InventorySession(
      id: data.id.present ? data.id.value : this.id,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      note: data.note.present ? data.note.value : this.note,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InventorySession(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, startedAt, completedAt, note);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InventorySession &&
          other.id == this.id &&
          other.startedAt == this.startedAt &&
          other.completedAt == this.completedAt &&
          other.note == this.note);
}

class InventorySessionsCompanion extends UpdateCompanion<InventorySession> {
  final Value<String> id;
  final Value<DateTime> startedAt;
  final Value<DateTime?> completedAt;
  final Value<String?> note;
  final Value<int> rowid;
  const InventorySessionsCompanion({
    this.id = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.note = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InventorySessionsCompanion.insert({
    required String id,
    required DateTime startedAt,
    this.completedAt = const Value.absent(),
    this.note = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       startedAt = Value(startedAt);
  static Insertable<InventorySession> custom({
    Expression<String>? id,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? completedAt,
    Expression<String>? note,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startedAt != null) 'started_at': startedAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (note != null) 'note': note,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InventorySessionsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? startedAt,
    Value<DateTime?>? completedAt,
    Value<String?>? note,
    Value<int>? rowid,
  }) {
    return InventorySessionsCompanion(
      id: id ?? this.id,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      note: note ?? this.note,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InventorySessionsCompanion(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('note: $note, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $InventoryLinesTable extends InventoryLines
    with TableInfo<$InventoryLinesTable, InventoryLine> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InventoryLinesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _articleIdMeta = const VerificationMeta(
    'articleId',
  );
  @override
  late final GeneratedColumn<String> articleId = GeneratedColumn<String>(
    'article_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countedQuantityMeta = const VerificationMeta(
    'countedQuantity',
  );
  @override
  late final GeneratedColumn<double> countedQuantity = GeneratedColumn<double>(
    'counted_quantity',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [sessionId, articleId, countedQuantity];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'inventory_lines';
  @override
  VerificationContext validateIntegrity(
    Insertable<InventoryLine> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('article_id')) {
      context.handle(
        _articleIdMeta,
        articleId.isAcceptableOrUnknown(data['article_id']!, _articleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_articleIdMeta);
    }
    if (data.containsKey('counted_quantity')) {
      context.handle(
        _countedQuantityMeta,
        countedQuantity.isAcceptableOrUnknown(
          data['counted_quantity']!,
          _countedQuantityMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_countedQuantityMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sessionId, articleId};
  @override
  InventoryLine map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InventoryLine(
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      articleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}article_id'],
      )!,
      countedQuantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}counted_quantity'],
      )!,
    );
  }

  @override
  $InventoryLinesTable createAlias(String alias) {
    return $InventoryLinesTable(attachedDatabase, alias);
  }
}

class InventoryLine extends DataClass implements Insertable<InventoryLine> {
  final String sessionId;
  final String articleId;
  final double countedQuantity;
  const InventoryLine({
    required this.sessionId,
    required this.articleId,
    required this.countedQuantity,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['session_id'] = Variable<String>(sessionId);
    map['article_id'] = Variable<String>(articleId);
    map['counted_quantity'] = Variable<double>(countedQuantity);
    return map;
  }

  InventoryLinesCompanion toCompanion(bool nullToAbsent) {
    return InventoryLinesCompanion(
      sessionId: Value(sessionId),
      articleId: Value(articleId),
      countedQuantity: Value(countedQuantity),
    );
  }

  factory InventoryLine.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InventoryLine(
      sessionId: serializer.fromJson<String>(json['sessionId']),
      articleId: serializer.fromJson<String>(json['articleId']),
      countedQuantity: serializer.fromJson<double>(json['countedQuantity']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sessionId': serializer.toJson<String>(sessionId),
      'articleId': serializer.toJson<String>(articleId),
      'countedQuantity': serializer.toJson<double>(countedQuantity),
    };
  }

  InventoryLine copyWith({
    String? sessionId,
    String? articleId,
    double? countedQuantity,
  }) => InventoryLine(
    sessionId: sessionId ?? this.sessionId,
    articleId: articleId ?? this.articleId,
    countedQuantity: countedQuantity ?? this.countedQuantity,
  );
  InventoryLine copyWithCompanion(InventoryLinesCompanion data) {
    return InventoryLine(
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      articleId: data.articleId.present ? data.articleId.value : this.articleId,
      countedQuantity: data.countedQuantity.present
          ? data.countedQuantity.value
          : this.countedQuantity,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InventoryLine(')
          ..write('sessionId: $sessionId, ')
          ..write('articleId: $articleId, ')
          ..write('countedQuantity: $countedQuantity')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sessionId, articleId, countedQuantity);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InventoryLine &&
          other.sessionId == this.sessionId &&
          other.articleId == this.articleId &&
          other.countedQuantity == this.countedQuantity);
}

class InventoryLinesCompanion extends UpdateCompanion<InventoryLine> {
  final Value<String> sessionId;
  final Value<String> articleId;
  final Value<double> countedQuantity;
  final Value<int> rowid;
  const InventoryLinesCompanion({
    this.sessionId = const Value.absent(),
    this.articleId = const Value.absent(),
    this.countedQuantity = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InventoryLinesCompanion.insert({
    required String sessionId,
    required String articleId,
    required double countedQuantity,
    this.rowid = const Value.absent(),
  }) : sessionId = Value(sessionId),
       articleId = Value(articleId),
       countedQuantity = Value(countedQuantity);
  static Insertable<InventoryLine> custom({
    Expression<String>? sessionId,
    Expression<String>? articleId,
    Expression<double>? countedQuantity,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sessionId != null) 'session_id': sessionId,
      if (articleId != null) 'article_id': articleId,
      if (countedQuantity != null) 'counted_quantity': countedQuantity,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InventoryLinesCompanion copyWith({
    Value<String>? sessionId,
    Value<String>? articleId,
    Value<double>? countedQuantity,
    Value<int>? rowid,
  }) {
    return InventoryLinesCompanion(
      sessionId: sessionId ?? this.sessionId,
      articleId: articleId ?? this.articleId,
      countedQuantity: countedQuantity ?? this.countedQuantity,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (articleId.present) {
      map['article_id'] = Variable<String>(articleId.value);
    }
    if (countedQuantity.present) {
      map['counted_quantity'] = Variable<double>(countedQuantity.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InventoryLinesCompanion(')
          ..write('sessionId: $sessionId, ')
          ..write('articleId: $articleId, ')
          ..write('countedQuantity: $countedQuantity, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ArticlesTable articles = $ArticlesTable(this);
  late final $InventorySessionsTable inventorySessions =
      $InventorySessionsTable(this);
  late final $InventoryLinesTable inventoryLines = $InventoryLinesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    articles,
    inventorySessions,
    inventoryLines,
  ];
}

typedef $$ArticlesTableCreateCompanionBuilder =
    ArticlesCompanion Function({
      required String id,
      required String supplier,
      required String sku,
      required String name,
      Value<String?> productUrl,
      required String unit,
      Value<int?> piecesPerPallet,
      required double targetQuantity,
      Value<int> sortOrder,
      Value<String?> notes,
      Value<bool> manualOrder,
      Value<int> rowid,
    });
typedef $$ArticlesTableUpdateCompanionBuilder =
    ArticlesCompanion Function({
      Value<String> id,
      Value<String> supplier,
      Value<String> sku,
      Value<String> name,
      Value<String?> productUrl,
      Value<String> unit,
      Value<int?> piecesPerPallet,
      Value<double> targetQuantity,
      Value<int> sortOrder,
      Value<String?> notes,
      Value<bool> manualOrder,
      Value<int> rowid,
    });

class $$ArticlesTableFilterComposer
    extends Composer<_$AppDatabase, $ArticlesTable> {
  $$ArticlesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get supplier => $composableBuilder(
    column: $table.supplier,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sku => $composableBuilder(
    column: $table.sku,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productUrl => $composableBuilder(
    column: $table.productUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get piecesPerPallet => $composableBuilder(
    column: $table.piecesPerPallet,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get targetQuantity => $composableBuilder(
    column: $table.targetQuantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get manualOrder => $composableBuilder(
    column: $table.manualOrder,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ArticlesTableOrderingComposer
    extends Composer<_$AppDatabase, $ArticlesTable> {
  $$ArticlesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get supplier => $composableBuilder(
    column: $table.supplier,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sku => $composableBuilder(
    column: $table.sku,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productUrl => $composableBuilder(
    column: $table.productUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get piecesPerPallet => $composableBuilder(
    column: $table.piecesPerPallet,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get targetQuantity => $composableBuilder(
    column: $table.targetQuantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get manualOrder => $composableBuilder(
    column: $table.manualOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ArticlesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ArticlesTable> {
  $$ArticlesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get supplier =>
      $composableBuilder(column: $table.supplier, builder: (column) => column);

  GeneratedColumn<String> get sku =>
      $composableBuilder(column: $table.sku, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get productUrl => $composableBuilder(
    column: $table.productUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<int> get piecesPerPallet => $composableBuilder(
    column: $table.piecesPerPallet,
    builder: (column) => column,
  );

  GeneratedColumn<double> get targetQuantity => $composableBuilder(
    column: $table.targetQuantity,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<bool> get manualOrder => $composableBuilder(
    column: $table.manualOrder,
    builder: (column) => column,
  );
}

class $$ArticlesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ArticlesTable,
          Article,
          $$ArticlesTableFilterComposer,
          $$ArticlesTableOrderingComposer,
          $$ArticlesTableAnnotationComposer,
          $$ArticlesTableCreateCompanionBuilder,
          $$ArticlesTableUpdateCompanionBuilder,
          (Article, BaseReferences<_$AppDatabase, $ArticlesTable, Article>),
          Article,
          PrefetchHooks Function()
        > {
  $$ArticlesTableTableManager(_$AppDatabase db, $ArticlesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ArticlesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ArticlesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ArticlesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> supplier = const Value.absent(),
                Value<String> sku = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> productUrl = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<int?> piecesPerPallet = const Value.absent(),
                Value<double> targetQuantity = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<bool> manualOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ArticlesCompanion(
                id: id,
                supplier: supplier,
                sku: sku,
                name: name,
                productUrl: productUrl,
                unit: unit,
                piecesPerPallet: piecesPerPallet,
                targetQuantity: targetQuantity,
                sortOrder: sortOrder,
                notes: notes,
                manualOrder: manualOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String supplier,
                required String sku,
                required String name,
                Value<String?> productUrl = const Value.absent(),
                required String unit,
                Value<int?> piecesPerPallet = const Value.absent(),
                required double targetQuantity,
                Value<int> sortOrder = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<bool> manualOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ArticlesCompanion.insert(
                id: id,
                supplier: supplier,
                sku: sku,
                name: name,
                productUrl: productUrl,
                unit: unit,
                piecesPerPallet: piecesPerPallet,
                targetQuantity: targetQuantity,
                sortOrder: sortOrder,
                notes: notes,
                manualOrder: manualOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ArticlesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ArticlesTable,
      Article,
      $$ArticlesTableFilterComposer,
      $$ArticlesTableOrderingComposer,
      $$ArticlesTableAnnotationComposer,
      $$ArticlesTableCreateCompanionBuilder,
      $$ArticlesTableUpdateCompanionBuilder,
      (Article, BaseReferences<_$AppDatabase, $ArticlesTable, Article>),
      Article,
      PrefetchHooks Function()
    >;
typedef $$InventorySessionsTableCreateCompanionBuilder =
    InventorySessionsCompanion Function({
      required String id,
      required DateTime startedAt,
      Value<DateTime?> completedAt,
      Value<String?> note,
      Value<int> rowid,
    });
typedef $$InventorySessionsTableUpdateCompanionBuilder =
    InventorySessionsCompanion Function({
      Value<String> id,
      Value<DateTime> startedAt,
      Value<DateTime?> completedAt,
      Value<String?> note,
      Value<int> rowid,
    });

class $$InventorySessionsTableFilterComposer
    extends Composer<_$AppDatabase, $InventorySessionsTable> {
  $$InventorySessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );
}

class $$InventorySessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $InventorySessionsTable> {
  $$InventorySessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$InventorySessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $InventorySessionsTable> {
  $$InventorySessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);
}

class $$InventorySessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InventorySessionsTable,
          InventorySession,
          $$InventorySessionsTableFilterComposer,
          $$InventorySessionsTableOrderingComposer,
          $$InventorySessionsTableAnnotationComposer,
          $$InventorySessionsTableCreateCompanionBuilder,
          $$InventorySessionsTableUpdateCompanionBuilder,
          (
            InventorySession,
            BaseReferences<
              _$AppDatabase,
              $InventorySessionsTable,
              InventorySession
            >,
          ),
          InventorySession,
          PrefetchHooks Function()
        > {
  $$InventorySessionsTableTableManager(
    _$AppDatabase db,
    $InventorySessionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InventorySessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InventorySessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InventorySessionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InventorySessionsCompanion(
                id: id,
                startedAt: startedAt,
                completedAt: completedAt,
                note: note,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime startedAt,
                Value<DateTime?> completedAt = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InventorySessionsCompanion.insert(
                id: id,
                startedAt: startedAt,
                completedAt: completedAt,
                note: note,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$InventorySessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InventorySessionsTable,
      InventorySession,
      $$InventorySessionsTableFilterComposer,
      $$InventorySessionsTableOrderingComposer,
      $$InventorySessionsTableAnnotationComposer,
      $$InventorySessionsTableCreateCompanionBuilder,
      $$InventorySessionsTableUpdateCompanionBuilder,
      (
        InventorySession,
        BaseReferences<
          _$AppDatabase,
          $InventorySessionsTable,
          InventorySession
        >,
      ),
      InventorySession,
      PrefetchHooks Function()
    >;
typedef $$InventoryLinesTableCreateCompanionBuilder =
    InventoryLinesCompanion Function({
      required String sessionId,
      required String articleId,
      required double countedQuantity,
      Value<int> rowid,
    });
typedef $$InventoryLinesTableUpdateCompanionBuilder =
    InventoryLinesCompanion Function({
      Value<String> sessionId,
      Value<String> articleId,
      Value<double> countedQuantity,
      Value<int> rowid,
    });

class $$InventoryLinesTableFilterComposer
    extends Composer<_$AppDatabase, $InventoryLinesTable> {
  $$InventoryLinesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get articleId => $composableBuilder(
    column: $table.articleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get countedQuantity => $composableBuilder(
    column: $table.countedQuantity,
    builder: (column) => ColumnFilters(column),
  );
}

class $$InventoryLinesTableOrderingComposer
    extends Composer<_$AppDatabase, $InventoryLinesTable> {
  $$InventoryLinesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get articleId => $composableBuilder(
    column: $table.articleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get countedQuantity => $composableBuilder(
    column: $table.countedQuantity,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$InventoryLinesTableAnnotationComposer
    extends Composer<_$AppDatabase, $InventoryLinesTable> {
  $$InventoryLinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<String> get articleId =>
      $composableBuilder(column: $table.articleId, builder: (column) => column);

  GeneratedColumn<double> get countedQuantity => $composableBuilder(
    column: $table.countedQuantity,
    builder: (column) => column,
  );
}

class $$InventoryLinesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InventoryLinesTable,
          InventoryLine,
          $$InventoryLinesTableFilterComposer,
          $$InventoryLinesTableOrderingComposer,
          $$InventoryLinesTableAnnotationComposer,
          $$InventoryLinesTableCreateCompanionBuilder,
          $$InventoryLinesTableUpdateCompanionBuilder,
          (
            InventoryLine,
            BaseReferences<_$AppDatabase, $InventoryLinesTable, InventoryLine>,
          ),
          InventoryLine,
          PrefetchHooks Function()
        > {
  $$InventoryLinesTableTableManager(
    _$AppDatabase db,
    $InventoryLinesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InventoryLinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InventoryLinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InventoryLinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sessionId = const Value.absent(),
                Value<String> articleId = const Value.absent(),
                Value<double> countedQuantity = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InventoryLinesCompanion(
                sessionId: sessionId,
                articleId: articleId,
                countedQuantity: countedQuantity,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sessionId,
                required String articleId,
                required double countedQuantity,
                Value<int> rowid = const Value.absent(),
              }) => InventoryLinesCompanion.insert(
                sessionId: sessionId,
                articleId: articleId,
                countedQuantity: countedQuantity,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$InventoryLinesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InventoryLinesTable,
      InventoryLine,
      $$InventoryLinesTableFilterComposer,
      $$InventoryLinesTableOrderingComposer,
      $$InventoryLinesTableAnnotationComposer,
      $$InventoryLinesTableCreateCompanionBuilder,
      $$InventoryLinesTableUpdateCompanionBuilder,
      (
        InventoryLine,
        BaseReferences<_$AppDatabase, $InventoryLinesTable, InventoryLine>,
      ),
      InventoryLine,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ArticlesTableTableManager get articles =>
      $$ArticlesTableTableManager(_db, _db.articles);
  $$InventorySessionsTableTableManager get inventorySessions =>
      $$InventorySessionsTableTableManager(_db, _db.inventorySessions);
  $$InventoryLinesTableTableManager get inventoryLines =>
      $$InventoryLinesTableTableManager(_db, _db.inventoryLines);
}
