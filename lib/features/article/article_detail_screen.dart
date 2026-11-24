import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/database/database.dart';
import '../../domain/article_price.dart';
import '../../domain/consumption.dart';
import '../../domain/date_labels.dart';
import '../../domain/inventory_math.dart';
import '../../domain/restock_forecast.dart';
import '../../domain/supplier.dart';
import '../../domain/inventory_status.dart';
import '../../domain/inventory_unit.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';
import '../../theme/stock_status_ui.dart';
import '../home/location_edit_dialog.dart';
import 'article_edit_screen.dart';

class ArticleDetailScreen extends ConsumerStatefulWidget {
  const ArticleDetailScreen({super.key, required this.articleId});

  final String articleId;

  @override
  ConsumerState<ArticleDetailScreen> createState() =>
      _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends ConsumerState<ArticleDetailScreen> {
  bool _fetchingPpp = false;
  bool _fetchingPrice = false;

  Future<void> _fetchPrice({
    required String articleId,
    required Supplier supplier,
    required String sku,
  }) async {
    setState(() => _fetchingPrice = true);
    try {
      final patch = await ref.read(articleRepositoryProvider).fetchUnitPrice(
            supplier: supplier,
            sku: sku,
          );
      if (!mounted) return;
      if (patch == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(StringsSv.priceNotFound)),
        );
        return;
      }
      await ref.read(articleRepositoryProvider).applyUnitPrice(
            articleId,
            unitPriceExVat: patch.unitPriceExVat,
            priceUnitLabel: patch.priceUnitLabel,
          );
      ref.invalidate(articlesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            StringsSv.priceFetched(
              formatPriceExVatLabel(
                unitPriceExVat: patch.unitPriceExVat,
                priceUnitLabel: patch.priceUnitLabel,
              ),
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _fetchingPrice = false);
    }
  }

  Future<void> _fetchPiecesPerPallet({
    required String articleId,
    required Supplier supplier,
    required String sku,
  }) async {
    setState(() => _fetchingPpp = true);
    try {
      final patch = await ref.read(articleRepositoryProvider).fetchPiecesPerPallet(
            supplier: supplier,
            sku: sku,
          );
      if (!mounted) return;
      if (patch == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(StringsSv.piecesPerPalletNotFound)),
        );
        return;
      }
      await ref.read(articleRepositoryProvider).applyPiecesPerPallet(
            articleId,
            piecesPerPallet: patch.piecesPerPallet,
            unit: patch.unitHint,
          );
      ref.invalidate(articlesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            StringsSv.piecesPerPalletFetched(patch.piecesPerPallet),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _fetchingPpp = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final articlesAsync = ref.watch(articlesProvider);

    return articlesAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        body: BauhausErrorState(error: e),
      ),
      data: (articles) {
        final matches =
            articles.where((view) => view.article.id == widget.articleId).toList();
        if (matches.isEmpty) {
          return Scaffold(
            appBar: const BauhausAppBar(),
            body: const BauhausEmptyState(title: StringsSv.articleNotFound),
          );
        }

        final view = matches.first;
        final article = view.article;
        final counted = view.lastCountedQuantity;
        final delta = inventoryDelta(
          targetQuantity: article.targetQuantity,
          countedQuantity: counted,
        );
        final status = StockStatus.fromDelta(counted != null ? delta : null);
        final secondaryTarget = secondaryPiecesLabel(
          quantity: article.targetQuantity,
          unit: view.unit,
          piecesPerPallet: article.piecesPerPallet,
        );
        final pppLabel = article.piecesPerPallet?.toString() ?? '–';

        return Scaffold(
          appBar: BauhausAppBar(
            title: Text(article.name),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ArticleEditScreen(articleId: article.id),
                    ),
                  );
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(BauhausSpacing.lg),
            children: [
              _StatusStrip(
                latest: counted == null
                    ? StringsSv.notCounted
                    : formatQuantity(counted, view.unit),
                deviation: deviationLabel(
                  counted: counted != null,
                  delta: counted != null ? delta : null,
                  unit: view.unit,
                  status: status,
                ),
                deviationColor: stockStatusColor(status),
                target: formatQuantity(article.targetQuantity, view.unit) +
                    (secondaryTarget != null ? '\n($secondaryTarget)' : ''),
              ),
              const SizedBox(height: BauhausSpacing.md),
              Text(
                formatPriceExVatLabel(
                  unitPriceExVat: article.unitPriceExVat,
                  priceUnitLabel: article.priceUnitLabel,
                ),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: BauhausColors.ink,
                    ),
              ),
              const SizedBox(height: BauhausSpacing.lg),
              BauhausSection(
                child: Column(
                  children: [
                    BauhausInfoRow(
                      label: StringsSv.supplier,
                      value: view.supplier.labelSv,
                    ),
                    BauhausInfoRow(label: StringsSv.sku, value: article.sku),
                    BauhausInfoRow(label: StringsSv.name, value: article.name),
                    BauhausInfoRow(
                      label: StringsSv.targetQuantity,
                      value: formatQuantity(article.targetQuantity, view.unit) +
                          (secondaryTarget != null ? ' ($secondaryTarget)' : ''),
                    ),
                    BauhausInfoRow(
                      label: StringsSv.piecesPerPallet,
                      value: pppLabel,
                      showDivider: article.notes?.isNotEmpty ?? false,
                    ),
                    if (article.notes?.isNotEmpty ?? false)
                      BauhausInfoRow(
                        label: StringsSv.notes,
                        value: article.notes!,
                        showDivider: false,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: BauhausSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => showLocationEditor(context, ref, article),
                  icon: const Icon(Icons.place_outlined, size: 18),
                  label: const Text(StringsSv.editLocation),
                ),
              ),
              const SizedBox(height: BauhausSpacing.lg),
              _UsageSection(
                article: article,
                counted: counted,
                unit: view.unit,
              ),
              const SizedBox(height: BauhausSpacing.lg),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(StringsSv.needsOrder),
                subtitle: const Text(StringsSv.needsOrderHint),
                value: article.manualOrder,
                onChanged: (value) => ref
                    .read(articleRepositoryProvider)
                    .setManualOrder(article.id, value),
              ),
              const SizedBox(height: BauhausSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _fetchingPrice
                      ? null
                      : () => _fetchPrice(
                            articleId: article.id,
                            supplier: view.supplier,
                            sku: article.sku,
                          ),
                  icon: _fetchingPrice
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.payments_outlined),
                  label: const Text(StringsSv.fetchPrice),
                ),
              ),
              const SizedBox(height: BauhausSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _fetchingPpp
                      ? null
                      : () => _fetchPiecesPerPallet(
                            articleId: article.id,
                            supplier: view.supplier,
                            sku: article.sku,
                          ),
                  icon: _fetchingPpp
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cloud_download_outlined),
                  label: const Text(StringsSv.fetchPiecesPerPallet),
                ),
              ),
              const SizedBox(height: BauhausSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: article.sku));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text(StringsSv.skuCopied)),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text(StringsSv.copySku),
                ),
              ),
              if (article.productUrl != null &&
                  article.productUrl!.isNotEmpty) ...[
                const SizedBox(height: BauhausSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _openUrl(context, article.productUrl!),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text(StringsSv.openProductPage),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(StringsSv.couldNotOpenUrl(url))),
      );
    }
  }
}

/// Förbrukning, täckning och tidigare räkningar.
///
/// Allt underlag kommer från avslutade inventeringar (`countHistory`); innan
/// dess finns inget att räkna på och sektionen säger det rakt ut.
class _UsageSection extends ConsumerWidget {
  const _UsageSection({
    required this.article,
    required this.counted,
    required this.unit,
  });

  final Article article;
  final double? counted;
  final InventoryUnit unit;

  static const _historyRows = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(articleHistoryProvider(article.id));

    return historyAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (history) {
        final samples = [
          for (final row in history)
            ConsumptionSample(at: row.countedAt, quantity: row.quantity),
        ];
        final perWeek = consumptionPerWeek(samples);
        final weeks = counted == null
            ? null
            : weeksOfCover(
                consumptionPerWeek: perWeek,
                currentQuantity: counted!,
              );
        final leadTimes =
            ref.watch(leadTimesProvider).asData?.value ?? defaultLeadTimes;
        final leadTime = leadTimes[
                Supplier.tryParse(article.supplier) ?? Supplier.rajapack] ??
            rajapackLeadTime;
        final forecast = forecastFor(
          samples: samples,
          currentQuantity: counted,
          leadTime: leadTime,
        );
        final suggested = suggestedOrderQuantity(
          forecast: forecast,
          currentQuantity: counted,
          leadTime: leadTime,
        );
        final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: BauhausColors.muted,
            );

        return BauhausSection(
          title: StringsSv.consumptionTitle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (perWeek == null) ...[
                Text(StringsSv.consumptionUnknown, style: muted),
              ] else ...[
                Text(
                  StringsSv.consumptionPerWeekLabel(perWeek),
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                if (weeks != null)
                  Padding(
                    padding: const EdgeInsets.only(top: BauhausSpacing.xs),
                    child: Text(
                      StringsSv.weeksOfCoverLabel(weeks),
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                if (forecast.usagePerDay != null)
                  Padding(
                    padding: const EdgeInsets.only(top: BauhausSpacing.xs),
                    child: Text(
                      StringsSv.usagePerDayLabel(
                        formatQuantity(forecast.usagePerDay!, unit),
                      ),
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                if (forecast.daysOfCover != null)
                  Padding(
                    padding: const EdgeInsets.only(top: BauhausSpacing.xs),
                    child: Text(
                      StringsSv.daysOfCoverLabel(forecast.daysOfCover!),
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                if (forecast.orderNow)
                  Padding(
                    padding: const EdgeInsets.only(top: BauhausSpacing.sm),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.notification_important_outlined,
                          size: 20,
                          color: BauhausColors.red,
                        ),
                        const SizedBox(width: BauhausSpacing.xs),
                        Expanded(
                          child: Text(
                            StringsSv.restockOrderNow(forecast.daysOfCover!),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: BauhausColors.red,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (forecast.reorderDate != null)
                  Padding(
                    padding: const EdgeInsets.only(top: BauhausSpacing.sm),
                    child: Text(
                      StringsSv.restockOrderBy(
                        formatDateWeekday(forecast.reorderDate!),
                      ),
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                if (suggested != null)
                  Padding(
                    padding: const EdgeInsets.only(top: BauhausSpacing.xs),
                    child: Text(
                      StringsSv.forecastSuggested(
                        formatQuantity(suggested, unit),
                      ),
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                if (forecast.orderNow && forecast.deliveryDate != null)
                  Padding(
                    padding: const EdgeInsets.only(top: BauhausSpacing.xs),
                    child: Text(
                      StringsSv.restockDelivery(
                        formatDateWeekday(forecast.deliveryDate!),
                      ),
                      style: muted,
                    ),
                  ),
                if (!forecast.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: BauhausSpacing.xs),
                    child: Text(
                      StringsSv.restockLeadTime(
                        leadTime.label,
                        leadTime.cutoffHour,
                      ),
                      style: muted,
                    ),
                  ),
              ],
              if (history.isNotEmpty) ...[
                const SizedBox(height: BauhausSpacing.md),
                Text(
                  StringsSv.articleHistory,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: BauhausSpacing.xs),
                for (var i = 0; i < history.length && i < _historyRows; i++)
                  BauhausInfoRow(
                    label: formatRelativeDay(history[i].countedAt),
                    value: formatQuantity(history[i].quantity, unit),
                    showDivider: i < history.length - 1 && i < _historyRows - 1,
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _StatusStrip extends StatelessWidget {
  const _StatusStrip({
    required this.latest,
    required this.deviation,
    required this.deviationColor,
    required this.target,
  });

  final String latest;
  final String deviation;
  final Color deviationColor;
  final String target;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: BauhausColors.divider),
        borderRadius: BauhausRadius.sm,
        color: BauhausColors.canvas,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: BauhausSpacing.md,
          vertical: BauhausSpacing.lg,
        ),
        child: Row(
          children: [
            Expanded(
              child: _StatBlock(
                label: StringsSv.latest,
                value: latest,
              ),
            ),
            Expanded(
              child: _StatBlock(
                label: StringsSv.deviation,
                value: deviation,
                valueColor: deviationColor,
              ),
            ),
            Expanded(
              child: _StatBlock(
                label: StringsSv.target,
                value: target,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatBlock extends StatelessWidget {
  const _StatBlock({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: BauhausColors.muted,
                fontWeight: FontWeight.w600,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: BauhausSpacing.xs),
        Text(
          value,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: valueColor ?? BauhausColors.ink,
              ),
        ),
      ],
    );
  }
}
