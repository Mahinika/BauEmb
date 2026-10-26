import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/article_repository.dart';
import '../../data/database/database.dart';
import '../../domain/inventory_math.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import 'article_edit_screen.dart';

class ArticleDetailScreen extends ConsumerWidget {
  const ArticleDetailScreen({super.key, required this.articleId});

  final String articleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(articleRepositoryProvider);

    return FutureBuilder<Article?>(
      future: repo.getById(articleId),
      builder: (context, snapshot) {
        final article = snapshot.data;
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (article == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Artikel hittades inte')),
          );
        }

        final view = ArticleView(article: article);
        final secondaryTarget = secondaryPiecesLabel(
          quantity: article.targetQuantity,
          unit: view.unit,
          piecesPerPallet: article.piecesPerPallet,
        );

        return Scaffold(
          appBar: AppBar(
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
              _InfoRow(label: StringsSv.supplier, value: view.supplier.labelSv),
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
                _InfoRow(label: StringsSv.notes, value: article.notes!),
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
        SnackBar(content: Text('Kunde inte öppna: $url')),
      );
    }
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 4),
          Text(value, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}
