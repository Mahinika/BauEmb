import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_widgets.dart';
import 'import_screen.dart';

class CatalogEmptyState extends StatelessWidget {
  const CatalogEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return BauhausEmptyState(
      icon: Icons.inventory_2_outlined,
      title: StringsSv.noArticles,
      message: StringsSv.noArticlesHint,
      action: FilledButton.icon(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const ImportScreen()),
        ),
        icon: const Icon(Icons.upload_file),
        label: const Text(StringsSv.importCatalog),
      ),
    );
  }
}

class FilteredEmptyState extends ConsumerWidget {
  const FilteredEmptyState({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BauhausEmptyState(
      title: StringsSv.noSearchResults,
      action: OutlinedButton(
        onPressed: () => clearArticleListFilters(ref),
        child: const Text(StringsSv.clearFilters),
      ),
    );
  }
}
