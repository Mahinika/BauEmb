import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';
import '../auth/sign_out_flow.dart';
import '../catalog/import_screen.dart';
import '../catalog/refresh_pieces_per_pallet_screen.dart';
import '../catalog/refresh_prices_screen.dart';
import '../history/history_screen.dart';
import '../home/article_reorder_screen.dart';
import '../team/team_setup_screen.dart';
import '../trash/trash_screen.dart';
import 'lead_times_screen.dart';
import 'settings_actions.dart';

/// Allt som inte hör till den dagliga räkningen, samlat på ett ställe så att
/// appraden bara behöver en menyikon.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authRequired = ref.watch(authRequiredProvider);
    final email = ref.watch(authUserProvider).asData?.value?.email;
    final cloud = ref.watch(cloudSyncProvider);

    return Scaffold(
      appBar: BauhausAppBar(title: const Text(StringsSv.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: BauhausSpacing.xl),
        children: [
          const BauhausSectionHeader(label: StringsSv.settingsCatalog),
          _ScreenTile(
            icon: Icons.upload_file,
            label: StringsSv.importCatalog,
            builder: (_) => const ImportScreen(),
          ),
          _ScreenTile(
            icon: Icons.layers_outlined,
            label: StringsSv.refreshPiecesPerPalletTitle,
            builder: (_) => const RefreshPiecesPerPalletScreen(),
          ),
          _ScreenTile(
            icon: Icons.payments_outlined,
            label: StringsSv.refreshPricesTitle,
            builder: (_) => const RefreshPricesScreen(),
          ),
          const BauhausSectionHeader(label: StringsSv.settingsInventory),
          _ScreenTile(
            icon: Icons.groups_outlined,
            label: StringsSv.teamMenu,
            builder: (_) => const TeamScreen(),
          ),
          _ScreenTile(
            icon: Icons.local_shipping_outlined,
            label: StringsSv.leadTimesTitle,
            builder: (_) => const LeadTimesScreen(),
          ),
          _ScreenTile(
            icon: Icons.reorder,
            label: StringsSv.reorderArticles,
            builder: (_) => const ArticleReorderScreen(),
          ),
          _ScreenTile(
            icon: Icons.history,
            label: StringsSv.historyTitle,
            builder: (_) => const HistoryScreen(),
          ),
          _ScreenTile(
            icon: Icons.delete_outline,
            label: StringsSv.trashTitle,
            builder: (_) => const TrashScreen(),
          ),
          if (authRequired) ...[
            const BauhausSectionHeader(label: StringsSv.settingsAccount),
            if (cloud != null)
              _ActionTile(
                icon: Icons.sync,
                label: StringsSv.syncNow,
                onTap: () => runManualSync(context, ref),
              ),
            _ActionTile(
              icon: Icons.backup_outlined,
              label: StringsSv.exportBackup,
              onTap: () => exportBackup(context, ref),
            ),
            _ActionTile(
              icon: Icons.logout,
              label: StringsSv.signOut,
              subtitle: email,
              onTap: () => confirmSignOut(context, ref),
            ),
          ],
          // Städning ligger för sig själv längst ner: det är sällanåtgärder
          // som inte ska ligga bredvid import och prisuppdatering.
          const BauhausSectionHeader(label: StringsSv.settingsMaintenance),
          _ActionTile(
            icon: Icons.cleaning_services_outlined,
            label: StringsSv.removeExamples,
            subtitle: StringsSv.removeExamplesHint,
            onTap: () => removeExampleArticles(context, ref),
          ),
          _ActionTile(
            icon: Icons.history_toggle_off,
            label: StringsSv.removeLegacy,
            subtitle: StringsSv.removeLegacyHint,
            onTap: () => removeLegacyArticles(context, ref),
          ),
        ],
      ),
    );
  }
}

class _ScreenTile extends StatelessWidget {
  const _ScreenTile({
    required this.icon,
    required this.label,
    required this.builder,
  });

  final IconData icon;
  final String label;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label, style: const TextStyle(fontSize: 16)),
      trailing: const Icon(
        Icons.chevron_right,
        color: BauhausColors.borderSubtle,
      ),
      minVerticalPadding: BauhausSpacing.sm,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: builder),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label, style: const TextStyle(fontSize: 16)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      minVerticalPadding: BauhausSpacing.sm,
      onTap: onTap,
    );
  }
}
