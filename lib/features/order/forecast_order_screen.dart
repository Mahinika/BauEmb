import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/inventory_repository.dart';
import '../../domain/date_labels.dart';
import '../../domain/inventory_math.dart';
import '../../domain/restock_forecast.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';
import '../article/article_detail_screen.dart';

/// Artiklar som behöver beställas nu, med förslag på mängd.
class ForecastOrderScreen extends ConsumerWidget {
  const ForecastOrderScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(sessionForecastOrdersProvider(sessionId));
    final muted = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: BauhausColors.muted,
        );

    return Scaffold(
      appBar: BauhausAppBar(title: const Text(StringsSv.forecastOrderTitle)),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => BauhausErrorState(error: e),
        data: (orders) {
          if (orders.isEmpty) {
            return const BauhausEmptyState(
              icon: Icons.check_circle_outline,
              title: StringsSv.forecastOrderEmpty,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(BauhausSpacing.md),
            itemCount: orders.length + 1,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: BauhausSpacing.sm),
                  child: Text(
                    StringsSv.forecastOrderCover(defaultOrderCoverDays),
                    style: muted,
                  ),
                );
              }
              final order = orders[index - 1];
              final suggested = order.suggestedQuantity;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  order.article.name,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  _subtitle(order),
                  style: muted,
                ),
                trailing: suggested == null
                    ? null
                    : Text(
                        StringsSv.forecastSuggested(
                          formatQuantity(suggested, order.unit),
                        ),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ArticleDetailScreen(
                      articleId: order.article.id,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _subtitle(ForecastOrder order) {
    final parts = <String>[];
    final days = order.forecast.daysOfCover;
    if (days != null) parts.add(StringsSv.daysOfCoverLabel(days));
    final reorderDate = order.forecast.reorderDate;
    if (reorderDate != null) {
      parts.add(StringsSv.restockOrderBy(formatDateWeekday(reorderDate)));
    }
    return parts.join(' · ');
  }
}
