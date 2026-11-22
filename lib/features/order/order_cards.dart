import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/article_repository.dart';
import '../../domain/article_price.dart';
import '../../domain/inventory_math.dart';
import '../../domain/restock_forecast.dart';
import '../../domain/supplier.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_theme.dart';
import 'on_the_way_label.dart';

/// Beställningslistan som kort: en artikel per rad, grupperad per leverantör,
/// med två 48 dp-knappar per rad (kopiera artikelnr och markera beställd).
class OrderCards extends StatelessWidget {
  const OrderCards({super.key, required this.lines, this.readOnly = false});

  final List<OrderLineView> lines;

  /// Läsvy: inga knappar, används för avslutade inventeringar.
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final groups = <Supplier, List<OrderLineView>>{};
    for (final line in lines) {
      groups.putIfAbsent(line.article.supplier, () => []).add(line);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final supplier in Supplier.values)
          if (groups[supplier]?.isNotEmpty ?? false) ...[
            _GroupHeader(
              label: supplier.labelSv,
              trailing: _groupSummary(groups[supplier]!),
            ),
            for (final line in groups[supplier]!)
              OrderCard(line: line, readOnly: readOnly),
          ],
      ],
    );
  }

  /// "3 artiklar · 12 400 kr" – summan hoppas över när priser saknas.
  String _groupSummary(List<OrderLineView> lines) {
    var total = 0.0;
    var known = false;
    for (final line in lines) {
      final article = line.article.article;
      final lineTotal = orderLineTotalExVat(
        unitPriceExVat: article.unitPriceExVat,
        priceUnitLabel: article.priceUnitLabel,
        quantityToOrder: line.suggestion.quantityToOrder,
        orderUnit: line.article.unit,
        piecesPerPallet: article.piecesPerPallet,
      );
      if (lineTotal == null) continue;
      known = true;
      total += lineTotal;
    }
    return [
      StringsSv.orderSupplierCount(lines.length),
      if (known) formatSekExVat(total),
    ].join(' · ');
  }
}

class OrderCard extends ConsumerWidget {
  const OrderCard({super.key, required this.line, this.readOnly = false});

  final OrderLineView line;
  final bool readOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = line.article;
    final article = view.article;
    final unit = view.unit;
    final quantity = line.suggestion.quantityToOrder;
    final lineTotal = orderLineTotalExVat(
      unitPriceExVat: article.unitPriceExVat,
      priceUnitLabel: article.priceUnitLabel,
      quantityToOrder: quantity,
      orderUnit: unit,
      piecesPerPallet: article.piecesPerPallet,
    );
    final subtitle = [
      article.sku,
      if (lineTotal != null) formatSekExVat(lineTotal),
    ].join(' · ');

    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
        BauhausSpacing.md,
        BauhausSpacing.sm,
        BauhausSpacing.md,
        BauhausSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  article.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: BauhausSpacing.sm),
              Text(
                '${StringsSv.orderThis} ${formatQuantity(quantity, unit)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: BauhausColors.muted),
          ),
          if (!readOnly) ...[
            const SizedBox(height: BauhausSpacing.sm),
            Row(
              children: [
                IconButton(
                  tooltip: StringsSv.copySku,
                  onPressed: () => _copySku(context, article.sku),
                  icon: const Icon(Icons.copy_all, size: 20),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    side: const BorderSide(color: BauhausColors.borderSubtle),
                  ),
                ),
                const SizedBox(width: BauhausSpacing.sm),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _markOrdered(context, ref),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text(StringsSv.markOrdered),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _copySku(BuildContext context, String sku) async {
    await Clipboard.setData(ClipboardData(text: sku));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(StringsSv.skuCopied)),
    );
  }

  Future<void> _markOrdered(BuildContext context, WidgetRef ref) async {
    final uid = ref.read(authUserProvider).asData?.value?.uid ?? '';
    final members = ref.read(teamMembersProvider).asData?.value ?? const [];
    final memberNames = {for (final m in members) m.uid: m.displayName};
    await ref.read(articleRepositoryProvider).markOrdered(
          line.article.article.id,
          orderedBy: uid,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          StringsSv.orderedByLabel(
            memberNames[uid] ?? uid,
            _shortDate(DateTime.now()),
          ),
        ),
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.label, required this.trailing});

  final String label;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: BauhausColors.canvas,
      padding: const EdgeInsets.fromLTRB(
        BauhausSpacing.md,
        BauhausSpacing.sm,
        BauhausSpacing.md,
        BauhausSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label.toUpperCase(),
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: BauhausColors.ink,
              ),
            ),
          ),
          Text(
            trailing,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: BauhausColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Artiklar som redan är beställda och är på väg in.
class OnTheWayList extends StatelessWidget {
  const OnTheWayList({
    super.key,
    required this.articles,
    required this.memberNames,
    required this.leadTimes,
  });

  final List<ArticleView> articles;
  final Map<String, String> memberNames;
  final Map<Supplier, LeadTime> leadTimes;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final view in articles) _row(context, view),
      ],
    );
  }

  Widget _row(BuildContext context, ArticleView view) {
    final subtitle = onTheWayLabel(
      view: view,
      memberNames: memberNames,
      leadTime: leadTimes[view.supplier] ?? rajapackLeadTime,
    );

    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: BauhausSpacing.md,
        vertical: BauhausSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  view.article.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: BauhausColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.local_shipping_outlined,
            size: 20,
            color: BauhausColors.muted,
          ),
        ],
      ),
    );
  }
}

String _shortDate(DateTime value) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${value.year}-${two(value.month)}-${two(value.day)}';
}
