import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/inventory_math.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import 'article_edit_screen.dart';

class ArticleDetailScreen extends ConsumerWidget {
  const ArticleDetailScreen({super.key, required this.articleId});

  final String articleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final articlesAsync = ref.watch(articlesProvider);

    return articlesAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) =>
          Scaffold(body: Center(child: Text('${StringsSv.errorPrefix}$e'))),
      data: (articles) {
        final matches =
            articles.where((view) => view.article.id == articleId).toList();
        if (matches.isEmpty) {
          return Scaffold(
            appBar: const BauhausAppBar(),
            body: const Center(child: Text(StringsSv.articleNotFound)),
          );
        }

        final view = matches.first;
        final article = view.article;
        final secondaryTarget = secondaryPiecesLabel(
          quantity: article.targetQuantity,
          unit: view.unit,
          piecesPerPallet: article.piecesPerPallet,
        );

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
            padding: const EdgeInsets.all(16),
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: BauhausColors.divider),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Column(
                  children: [
                    _InfoRow(
                      label: StringsSv.supplier,
                      value: view.supplier.labelSv,
                    ),
                    _InfoRow(label: StringsSv.sku, value: article.sku),
                    _InfoRow(label: StringsSv.name, value: article.name),
                    _InfoRow(
                      label: StringsSv.targetQuantity,
                      value: formatQuantity(article.targetQuantity, view.unit) +
                          (secondaryTarget != null ? ' ($secondaryTarget)' : ''),
                    ),
                    if (article.piecesPerPallet != null)
                      _InfoRow(
                        label: StringsSv.piecesPerPallet,
                        value: article.piecesPerPallet.toString(),
                      ),
                    if (article.notes?.isNotEmpty ?? false)
                      _InfoRow(
                        label: StringsSv.notes,
                        value: article.notes!,
                        showDivider: false,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(StringsSv.needsOrder),
                subtitle: const Text(StringsSv.needsOrderHint),
                value: article.manualOrder,
                onChanged: (value) => ref
                    .read(articleRepositoryProvider)
                    .setManualOrder(article.id, value),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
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
                  if (article.productUrl != null &&
                      article.productUrl!.isNotEmpty)
                    FilledButton.icon(
                      onPressed: () => _openUrl(context, article.productUrl!),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text(StringsSv.openProductPage),
                    ),
                ],
              ),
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.showDivider = true,
  });

  final String label;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.of(context).textTheme.labelMedium?.copyWith(
          color: BauhausColors.muted,
          fontWeight: FontWeight.w600,
        );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: showDivider
            ? const Border(bottom: BorderSide(color: BauhausColors.divider))
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: labelStyle),
            const SizedBox(height: 4),
            Text(value, style: Theme.of(context).textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}
