import '../../data/article_repository.dart';
import '../../domain/date_labels.dart';
import '../../domain/restock_forecast.dart';
import '../../strings_sv.dart';

/// Radtext för en artikel som är beställd: vem som beställde, när, och när den
/// beräknas komma in. Leveransdagen räknas med leverantörens leveranstid och
/// klockgräns, så den stämmer även över helger.
String onTheWayLabel({
  required ArticleView view,
  required Map<String, String> memberNames,
  required LeadTime leadTime,
}) {
  final orderedAt = view.article.orderedAt;
  if (orderedAt == null) return view.supplier.labelSv;
  final orderedBy = view.article.orderedBy;
  final delivery = expectedDelivery(orderedAt: orderedAt, leadTime: leadTime);
  return [
    StringsSv.orderedByLabel(
      memberNames[orderedBy] ?? orderedBy ?? '–',
      formatDate(orderedAt),
    ),
    StringsSv.deliveryExpected(formatDateWeekday(delivery)),
  ].join(' · ');
}
