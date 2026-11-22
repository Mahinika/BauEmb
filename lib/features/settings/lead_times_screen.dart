import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/restock_forecast.dart';
import '../../domain/supplier.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';

/// Leveranstid och klockgräns per leverantör. Sparas lokalt och slår igenom
/// direkt i förbrukningsprognosen.
class LeadTimesScreen extends ConsumerWidget {
  const LeadTimesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leadTimes =
        ref.watch(leadTimesProvider).asData?.value ?? defaultLeadTimes;
    final muted = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: BauhausColors.muted,
        );

    return Scaffold(
      appBar: BauhausAppBar(
        title: const Text(StringsSv.leadTimesTitle),
        actions: [
          IconButton(
            tooltip: StringsSv.leadTimeReset,
            icon: const Icon(Icons.restart_alt),
            onPressed: () => _reset(context, ref),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(BauhausSpacing.lg),
        children: [
          Text(StringsSv.leadTimesNote, style: muted),
          const SizedBox(height: BauhausSpacing.lg),
          for (final supplier in Supplier.values)
            Padding(
              padding: const EdgeInsets.only(bottom: BauhausSpacing.lg),
              child: BauhausSection(
                title: supplier.labelSv,
                child: Column(
                  children: [
                    _StepperRow(
                      label: StringsSv.leadTimeDaysLabel,
                      value: StringsSv.leadTimeDays(leadTimes[supplier]!.days),
                      onMinus: leadTimes[supplier]!.days > 1
                          ? () => _saveDays(
                                context,
                                ref,
                                supplier,
                                leadTimes[supplier]!.days - 1,
                              )
                          : null,
                      onPlus: leadTimes[supplier]!.days < 14
                          ? () => _saveDays(
                                context,
                                ref,
                                supplier,
                                leadTimes[supplier]!.days + 1,
                              )
                          : null,
                    ),
                    _StepperRow(
                      label: StringsSv.leadTimeCutoffLabel,
                      value: StringsSv.leadTimeCutoff(
                        leadTimes[supplier]!.cutoffHour,
                      ),
                      onMinus: () => _saveCutoff(
                        context,
                        ref,
                        supplier,
                        leadTimes[supplier]!.cutoffHour - 1,
                      ),
                      onPlus: () => _saveCutoff(
                        context,
                        ref,
                        supplier,
                        leadTimes[supplier]!.cutoffHour + 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _saveDays(
    BuildContext context,
    WidgetRef ref,
    Supplier supplier,
    int days,
  ) async {
    final current = ref.read(leadTimesProvider).asData?.value[supplier] ??
        defaultLeadTimes[supplier]!;
    await ref.read(leadTimeStoreProvider).save(
          supplier,
          LeadTime(days: days, cutoffHour: current.cutoffHour),
        );
    if (!context.mounted) return;
    _tell(context, StringsSv.leadTimeSaved);
  }

  Future<void> _saveCutoff(
    BuildContext context,
    WidgetRef ref,
    Supplier supplier,
    int cutoffHour,
  ) async {
    final clamped = cutoffHour.clamp(0, 23);
    final current = ref.read(leadTimesProvider).asData?.value[supplier] ??
        defaultLeadTimes[supplier]!;
    await ref.read(leadTimeStoreProvider).save(
          supplier,
          LeadTime(days: current.days, cutoffHour: clamped),
        );
    if (!context.mounted) return;
    _tell(context, StringsSv.leadTimeSaved);
  }

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    await ref.read(leadTimeStoreProvider).reset();
    if (!context.mounted) return;
    _tell(context, StringsSv.leadTimeResetDone);
  }

  void _tell(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }
}

/// Rad med 48 dp-knappar, samma känsla som räknestege i inventeringen.
class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
        ),
        IconButton(
          tooltip: StringsSv.decrease,
          onPressed: onMinus,
          icon: const Icon(Icons.remove, size: 22),
          style: IconButton.styleFrom(
            minimumSize: const Size(48, 48),
            side: const BorderSide(color: BauhausColors.borderSubtle),
          ),
        ),
        SizedBox(
          width: 104,
          child: Text(
            value,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        IconButton(
          tooltip: StringsSv.increase,
          onPressed: onPlus,
          icon: const Icon(Icons.add, size: 22),
          style: IconButton.styleFrom(
            minimumSize: const Size(48, 48),
            side: const BorderSide(color: BauhausColors.borderSubtle),
          ),
        ),
      ],
    );
  }
}
