import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../data/article_repository.dart';
import '../../data/database/database.dart';
import '../../data/trash/trash_store.dart';
import '../../data/user_message.dart';
import '../../domain/article_limits.dart';
import '../../domain/article_price.dart';
import '../../domain/consumption.dart';
import '../../domain/inventory_math.dart';
import '../../domain/inventory_unit.dart';
import '../../domain/product_lookup_result.dart';
import '../../domain/supplier.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';

const _uuid = Uuid();

class ArticleEditScreen extends ConsumerStatefulWidget {
  const ArticleEditScreen({
    super.key,
    this.articleId,
    this.initialSupplier,
    this.initialSku,
    this.initialName,
    this.initialProductUrl,
  });

  final String? articleId;
  final Supplier? initialSupplier;
  final String? initialSku;
  final String? initialName;
  final String? initialProductUrl;

  @override
  ConsumerState<ArticleEditScreen> createState() => _ArticleEditScreenState();
}

class _ArticleEditScreenState extends ConsumerState<ArticleEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _sku;
  late final TextEditingController _name;
  late final TextEditingController _url;
  late final TextEditingController _ppp;
  late final TextEditingController _price;
  late final TextEditingController _priceUnit;
  late final TextEditingController _target;
  late final TextEditingController _sort;
  late final TextEditingController _notes;

  Supplier _supplier = Supplier.rajapack;
  InventoryUnit _unit = InventoryUnit.piece;
  bool _loading = true;
  bool _fetchingInfo = false;
  bool _suggestingTarget = false;

  @override
  void initState() {
    super.initState();
    _sku = TextEditingController();
    _name = TextEditingController();
    _url = TextEditingController();
    _ppp = TextEditingController();
    _price = TextEditingController();
    _priceUnit = TextEditingController();
    _target = TextEditingController(text: '0');
    _sort = TextEditingController(text: '0');
    _notes = TextEditingController();
    _load();
  }

  Future<void> _load() async {
    final id = widget.articleId;
    if (id != null) {
      final article = await ref.read(articleRepositoryProvider).getById(id);
      if (article != null && mounted) {
        _supplier = Supplier.values.byName(article.supplier);
        _unit = InventoryUnit.values.byName(article.unit);
        _sku.text = article.sku;
        _name.text = article.name;
        _url.text = article.productUrl ?? '';
        _ppp.text = article.piecesPerPallet?.toString() ?? '';
        _price.text = article.unitPriceExVat == null
            ? ''
            : _formatNum(article.unitPriceExVat!);
        _priceUnit.text = article.priceUnitLabel ?? '';
        _target.text = _formatNum(article.targetQuantity);
        _sort.text = article.sortOrder.toString();
        _notes.text = article.notes ?? '';
      }
    } else if (mounted) {
      if (widget.initialSupplier != null) {
        _supplier = widget.initialSupplier!;
      }
      if (widget.initialSku != null) _sku.text = widget.initialSku!;
      if (widget.initialName != null) _name.text = widget.initialName!;
      if (widget.initialProductUrl != null) {
        _url.text = widget.initialProductUrl!;
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _sku.dispose();
    _name.dispose();
    _url.dispose();
    _ppp.dispose();
    _price.dispose();
    _priceUnit.dispose();
    _target.dispose();
    _sort.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _fetchProductInfo() async {
    final sku = _sku.text.trim();
    if (sku.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(StringsSv.enterSkuFirst)),
      );
      return;
    }

    setState(() => _fetchingInfo = true);
    try {
      final response = await ref.read(productLookupServiceProvider).lookup(
            supplier: _supplier,
            sku: sku,
          );

      ProductLookupResult? picked;
      if (response.isSingle) {
        picked = response.candidates.first;
      } else {
        if (!mounted) return;
        picked = await showDialog<ProductLookupResult>(
          context: context,
          builder: (ctx) => SimpleDialog(
            title: const Text(StringsSv.pickProduct),
            contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Text(StringsSv.pickProductHint),
              ),
              ...response.candidates.map(
                (c) => SimpleDialogOption(
                  onPressed: () => Navigator.pop(ctx, c),
                  child: ListTile(
                    title: Text(c.name),
                    subtitle: Text('${c.sku}\n${c.productUrl}',
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ),
            ],
          ),
        );
      }

      if (picked != null && mounted) {
        _applyLookupResult(picked);
        final messages = <String>[];
        final ppp = picked.piecesPerPallet;
        if (ppp != null) {
          messages.add(StringsSv.piecesPerPalletFetched(ppp));
        }
        if (picked.unitPriceExVat != null) {
          messages.add(
            StringsSv.priceFetched(
              formatPriceExVatLabel(
                unitPriceExVat: picked.unitPriceExVat,
                priceUnitLabel: picked.priceUnitLabel,
              ),
            ),
          );
        }
        if (messages.isEmpty) {
          messages.add(StringsSv.piecesPerPalletNotFound);
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(messages.join('\n'))),
        );
      }
    } on ProductLookupException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${StringsSv.fetchFailed}\n${e.message}')),
        );
      }
    } finally {
      if (mounted) setState(() => _fetchingInfo = false);
    }
  }

  void _applyLookupResult(ProductLookupResult result) {
    setState(() {
      _sku.text = result.sku;
      _name.text = result.name;
      _url.text = result.productUrl;
      if (result.piecesPerPallet != null) {
        _ppp.text = result.piecesPerPallet.toString();
      }
      if (result.unitPriceExVat != null) {
        _price.text = _formatNum(result.unitPriceExVat!);
      }
      if (result.priceUnitLabel != null &&
          result.priceUnitLabel!.trim().isNotEmpty) {
        _priceUnit.text = result.priceUnitLabel!.trim();
      }
      if (result.unitHint != null) {
        _unit = result.unitHint!;
      }
    });
  }

  /// Föreslår ett mål som räcker åtta veckor, utifrån förbrukningen i
  /// avslutade inventeringar. Fyller bara i fältet — inget sparas förrän
  /// användaren trycker Spara.
  Future<void> _suggestTarget() async {
    final id = widget.articleId;
    if (id == null) return;
    setState(() => _suggestingTarget = true);
    try {
      final history = await ref.read(articleRepositoryProvider).countHistory(id);
      final perWeek = consumptionPerWeek([
        for (final row in history)
          ConsumptionSample(at: row.countedAt, quantity: row.quantity),
      ]);
      final suggested = targetForWeeks(
        consumptionPerWeek: perWeek,
        maxTarget: ArticleLimits.maxTargetQuantity,
      );
      if (!mounted) return;
      if (suggested == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(StringsSv.suggestTargetNoData)),
        );
        return;
      }
      setState(() {
        _target.text = _formatNum(suggested);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            StringsSv.suggestTargetApplied(
              formatQuantity(suggested, _unit),
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _suggestingTarget = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final repo = ref.read(articleRepositoryProvider);
    final id = widget.articleId ?? _uuid.v4();
    final ppp = int.tryParse(_ppp.text.trim());
    final priceRaw = _price.text.trim();
    final unitPrice = priceRaw.isEmpty
        ? null
        : double.tryParse(priceRaw.replaceAll(',', '.'));
    final priceUnitLabel = _priceUnit.text.trim();
    final target = double.parse(_target.text.trim().replaceAll(',', '.'));
    final sort = int.tryParse(_sort.text.trim()) ?? 0;

    try {
      await repo.upsert(
        ArticlesCompanion.insert(
          id: id,
          supplier: _supplier.storageKey,
          sku: _sku.text.trim(),
          name: _name.text.trim(),
          productUrl: Value(
            _url.text.trim().isEmpty ? null : _url.text.trim(),
          ),
          unit: _unit.storageKey,
          piecesPerPallet: Value(ppp),
          unitPriceExVat: Value(unitPrice),
          priceUnitLabel: Value(
            canonicalPriceUnitSuffix(
              priceUnitLabel.isEmpty ? null : priceUnitLabel,
            ),
          ),
          targetQuantity: target,
          sortOrder: Value(sort),
          notes: Value(_notes.text.trim().isEmpty ? null : _notes.text.trim()),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(userMessage(e))),
      );
      return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final id = widget.articleId;
    if (id == null) return;
    // Allt som behöver skärmens context fångas innan dialogen, så inget
    // används efter ett await.
    final name = _name.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
    final confirm = await showBauhausConfirmDialog(
      context: context,
      title: StringsSv.delete,
      message: StringsSv.deleteArticleConfirm,
      confirmLabel: StringsSv.delete,
      destructive: true,
    );
    if (confirm != true) return;

    final repo = ref.read(articleRepositoryProvider);
    final trash = ref.read(trashStoreProvider);
    try {
      await repo.deleteById(id);
      if (!mounted) return;
      navigator.pop();
      // Skärmen är på väg bort: allt som behövs för ångra fångas här ovan.
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            name.isEmpty
                ? StringsSv.articleDeleted
                : StringsSv.articleDeletedName(name),
          ),
          duration: const Duration(seconds: 8),
          action: SnackBarAction(
            label: StringsSv.undo,
            onPressed: () => _undoDelete(
              container: container,
              repo: repo,
              trash: trash,
              messenger: messenger,
              articleId: id,
              name: name,
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(userMessage(e))),
      );
    }
  }

  /// Lägger tillbaka en artikel som just raderats, via papperskorgen.
  Future<void> _undoDelete({
    required ProviderContainer container,
    required ArticleRepository repo,
    required TrashStore trash,
    required ScaffoldMessengerState messenger,
    required String articleId,
    required String name,
  }) async {
    try {
      final entry = await trash.entryFor(articleId);
      if (entry == null) return;
      await repo.upsert(entry.article.toCompanion(false));
      await trash.remove(articleId);
      container.invalidate(articlesProvider);
      container.invalidate(trashProvider);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            name.isEmpty
                ? StringsSv.trashRestored(entry.article.name)
                : StringsSv.trashRestored(name),
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(userMessage(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: BauhausAppBar(
        title: Text(
          widget.articleId == null ? StringsSv.addArticle : StringsSv.editArticle,
        ),
        actions: [
          if (widget.articleId != null)
            IconButton(
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(BauhausSpacing.lg),
          children: [
            BauhausSection(
              title: StringsSv.supplier,
              child: Column(
                children: [
                  DropdownButtonFormField<Supplier>(
              initialValue: _supplier,
              decoration: const InputDecoration(labelText: StringsSv.supplier),
              items: Supplier.values
                  .map(
                    (s) => DropdownMenuItem(value: s, child: Text(s.labelSv)),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _supplier = v ?? _supplier),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      BauhausSpacing.md,
                      0,
                      BauhausSpacing.md,
                      BauhausSpacing.sm,
                    ),
                    child: TextFormField(
                      controller: _sku,
                      decoration:
                          const InputDecoration(labelText: StringsSv.sku),
                      textCapitalization: TextCapitalization.characters,
                      validator: validateArticleSku,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      BauhausSpacing.md,
                      0,
                      BauhausSpacing.md,
                      BauhausSpacing.sm,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: _fetchingInfo ? null : _fetchProductInfo,
                        icon: _fetchingInfo
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.cloud_download_outlined),
                        label: Text(
                          _fetchingInfo
                              ? StringsSv.fetchingInfo
                              : StringsSv.fetchInfo,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      BauhausSpacing.md,
                      0,
                      BauhausSpacing.md,
                      BauhausSpacing.sm,
                    ),
                    child: TextFormField(
                      controller: _name,
                      decoration:
                          const InputDecoration(labelText: StringsSv.name),
                      validator: validateArticleName,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      BauhausSpacing.md,
                      0,
                      BauhausSpacing.md,
                      BauhausSpacing.sm,
                    ),
                    child: TextFormField(
                      controller: _url,
                      decoration: const InputDecoration(
                        labelText: StringsSv.productUrl,
                      ),
                      keyboardType: TextInputType.url,
                      validator: validateProductUrl,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: BauhausSpacing.lg),
            BauhausSection(
              title: StringsSv.quantity,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      BauhausSpacing.md,
                      BauhausSpacing.sm,
                      BauhausSpacing.md,
                      BauhausSpacing.sm,
                    ),
                    child: DropdownButtonFormField<InventoryUnit>(
                      initialValue: _unit,
                      decoration:
                          const InputDecoration(labelText: StringsSv.unit),
                      items: InventoryUnit.values
                          .map(
                            (u) => DropdownMenuItem(
                              value: u,
                              child: Text(u.labelSv),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _unit = v ?? _unit),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      BauhausSpacing.md,
                      0,
                      BauhausSpacing.md,
                      BauhausSpacing.sm,
                    ),
                    child: TextFormField(
                      controller: _ppp,
                      decoration: const InputDecoration(
                        labelText: StringsSv.piecesPerPallet,
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final raw = v?.trim() ?? '';
                        if (raw.isEmpty) return null;
                        final parsed = int.tryParse(raw);
                        if (parsed == null) return StringsSv.invalidNumber;
                        return validatePiecesPerPallet(parsed);
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      BauhausSpacing.md,
                      0,
                      BauhausSpacing.md,
                      BauhausSpacing.sm,
                    ),
                    child: TextFormField(
                      controller: _price,
                      decoration: const InputDecoration(
                        labelText: StringsSv.unitPriceExVat,
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (v) {
                        final raw = v?.trim() ?? '';
                        if (raw.isEmpty) return null;
                        final parsed = double.tryParse(raw.replaceAll(',', '.'));
                        if (parsed == null) return StringsSv.invalidNumber;
                        return validateUnitPrice(parsed);
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      BauhausSpacing.md,
                      0,
                      BauhausSpacing.md,
                      BauhausSpacing.sm,
                    ),
                    child: TextFormField(
                      controller: _priceUnit,
                      decoration: const InputDecoration(
                        labelText: StringsSv.priceUnitLabel,
                        hintText: StringsSv.priceUnitLabelHint,
                      ),
                      validator: validatePriceUnitLabel,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      BauhausSpacing.md,
                      0,
                      BauhausSpacing.md,
                      BauhausSpacing.sm,
                    ),
                    child: TextFormField(
                      controller: _target,
                      decoration: const InputDecoration(
                        labelText: StringsSv.targetQuantity,
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return StringsSv.targetRequired;
                        }
                        final parsed = double.tryParse(v.replaceAll(',', '.'));
                        if (parsed == null) return StringsSv.invalidNumber;
                        return validateTargetQuantity(parsed);
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      BauhausSpacing.md,
                      0,
                      BauhausSpacing.md,
                      0,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: _suggestingTarget || widget.articleId == null
                            ? null
                            : _suggestTarget,
                        icon: const Icon(Icons.auto_graph, size: 18),
                        label: const Text(StringsSv.suggestTargetFromUsage),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      BauhausSpacing.md,
                      0,
                      BauhausSpacing.md,
                      BauhausSpacing.sm,
                    ),
                    child: TextFormField(
                      controller: _sort,
                      decoration:
                          const InputDecoration(labelText: StringsSv.sortOrder),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final raw = v?.trim() ?? '';
                        if (raw.isEmpty) return null;
                        final parsed = int.tryParse(raw);
                        if (parsed == null) return StringsSv.invalidNumber;
                        return validateSortOrder(parsed);
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      BauhausSpacing.md,
                      0,
                      BauhausSpacing.md,
                      BauhausSpacing.md,
                    ),
                    child: TextFormField(
                      controller: _notes,
                      decoration:
                          const InputDecoration(labelText: StringsSv.notes),
                      maxLines: 3,
                      validator: validateNotes,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: BauhausSpacing.xl),
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Theme.of(context).dividerColor),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(BauhausSpacing.lg),
            child: FilledButton(
              onPressed: _save,
              child: const Text(StringsSv.save),
            ),
          ),
        ),
      ),
    );
  }

  String _formatNum(double n) {
    if (n == n.roundToDouble()) return n.round().toString();
    return n.toString();
  }
}
