import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/date_labels.dart';
import '../../domain/sync_status.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_theme.dart';

/// Pricken i appraden som svarar på "är allt uppe på servern?" utan att man
/// behöver öppna en meny: grön när allt är synkat, gul när inget hänt än (eller
/// när senaste synken är gammal), röd när raderingar fortfarande väntar.
///
/// Ett tryck visar samma sanning i text.
class SyncStatusDot extends ConsumerWidget {
  const SyncStatusDot({super.key});

  /// En synk som är äldre än så här räknas som osäker: telefonen kan ha legat
  /// i fickan medan andra ändrade i lagret.
  static const staleAfter = Duration(minutes: 30);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Utan inloggning finns ingen server att synka mot.
    if (!ref.watch(authRequiredProvider)) return const SizedBox.shrink();
    if (ref.watch(cloudSyncProvider) == null) return const SizedBox.shrink();

    final status =
        ref.watch(syncStatusProvider).asData?.value ?? const SyncStatus();
    final color = syncDotColor(status, now: DateTime.now());

    return Tooltip(
      message: StringsSv.syncStatusTooltip,
      child: InkResponse(
        radius: 24,
        onTap: () => _showStatus(context, status),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: BauhausSpacing.sm),
          child: Center(
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
        ),
      ),
    );
  }

  void _showStatus(BuildContext context, SyncStatus status) {
    final parts = <String>[
      if (status.lastSyncedAt != null)
        StringsSv.lastSynced(
          formatShortStamp(status.lastSyncedAt!, now: DateTime.now()),
        ),
      if (status.hasPending) StringsSv.pendingDeletes(status.pendingDeletes),
    ];
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          parts.isEmpty ? StringsSv.syncNever : parts.join(' · '),
        ),
      ),
    );
  }
}

/// Färgen på synkpricken. Ren funktion så den går att testa utan widgetträd.
Color syncDotColor(SyncStatus status, {required DateTime now}) {
  if (status.hasPending) return BauhausColors.red;
  final last = status.lastSyncedAt;
  if (last == null) return BauhausColors.yellow;
  if (now.difference(last) > SyncStatusDot.staleAfter) {
    return BauhausColors.yellow;
  }
  return BauhausColors.statusOk;
}
