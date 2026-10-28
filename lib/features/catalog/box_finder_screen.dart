import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/product_lookup/html_parse_utils.dart';
import '../../domain/article_price.dart';
import '../../domain/box_dimensions.dart';
import '../../domain/box_finder.dart';
import '../../domain/product_lookup_result.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../article/article_detail_screen.dart';
import '../article/article_edit_screen.dart';

class BoxFinderScreen extends ConsumerStatefulWidget {
  const BoxFinderScreen({super.key, this.embeddedInShell = false});

  final bool embeddedInShell;

  @override
  ConsumerState<BoxFinderScreen> createState() => _BoxFinderScreenState();
}

class _BoxFinderScreenState extends ConsumerState<BoxFinderScreen> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  BoxFinderSearchResult? _result;
  bool _searching = false;
  String? _formatError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final raw = _controller.text.trim();
    if (parseDimensionQuery(raw) == null) {
      setState(() {
        _formatError = StringsSv.boxFinderInvalidFormat;
        _result = null;
      });
      return;
    }
    setState(() {
      _formatError = null;
      _searching = true;
      _result = null;
    });
    try {
      final result =
          await ref.read(boxFinderServiceProvider).search(raw);
      if (!mounted) return;
      setState(() => _result = result);
    } on ProductLookupException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  String? _articleIdFor(BoxFinderCandidate hit) {
    final articles = ref.read(articlesProvider).asData?.value;
    if (articles == null) return null;
    final key = normalizeSkuKey(hit.sku);
    for (final view in articles) {
      if (view.supplier == hit.supplier &&
          normalizeSkuKey(view.article.sku) == key) {
        return view.article.id;
      }
    }
    return null;
  }

  Future<void> _openProduct(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(StringsSv.fetchFailed)),
      );
    }
  }

  void _openHit(BoxFinderCandidate hit) {
    final articleId = _articleIdFor(hit);
    if (articleId != null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ArticleDetailScreen(articleId: articleId),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ArticleEditScreen(
          initialSupplier: hit.supplier,
          initialSku: hit.sku,
          initialName: hit.name,
          initialProductUrl: hit.productUrl,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BauhausAppBar(
        title: const Text(StringsSv.boxFinderTitle),
        automaticallyImplyLeading: !widget.embeddedInShell,
      ),
      body: ListView(
        padding: const EdgeInsets.all(BauhausSpacing.lg),
        children: [
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _controller,
                  decoration: InputDecoration(
                    labelText: StringsSv.boxFinderRequested,
                    hintText: StringsSv.boxFinderHint,
                    errorText: _formatError,
                  ),
                  textInputAction: TextInputAction.search,
                  onFieldSubmitted: (_) => _search(),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _searching ? null : _search,
                  icon: _searching
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search),
                  label: Text(
                    _searching
                        ? StringsSv.boxFinderSearching
                        : StringsSv.boxFinderSearch,
                  ),
                ),
              ],
            ),
          ),
          if (_result != null) ...[
            const SizedBox(height: 24),
            _buildResults(context, _result!),
          ],
        ],
      ),
    );
  }

  Widget _buildResults(BuildContext context, BoxFinderSearchResult result) {
    final best = result.overallBest;
    if (best == null &&
        result.rajapack.candidates.isEmpty &&
        result.pacson.candidates.isEmpty) {
      return Text(
        StringsSv.boxFinderNoResults,
        style: Theme.of(context).textTheme.bodyLarge,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${StringsSv.boxFinderRequested}: ${result.requested.label}',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        if (best != null) ...[
          const SizedBox(height: 16),
          Text(
            StringsSv.boxFinderBest,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          _HitCard(
            hit: best,
            inCatalog: _articleIdFor(best) != null,
            onOpenProduct: () => _openProduct(best.productUrl),
            onPrimary: () => _openHit(best),
          ),
        ],
        const SizedBox(height: 20),
        _SupplierSection(
          title: StringsSv.boxFinderRajapack,
          result: result.rajapack,
          articleIdFor: _articleIdFor,
          onOpenProduct: _openProduct,
          onPrimary: _openHit,
        ),
        const SizedBox(height: 16),
        _SupplierSection(
          title: StringsSv.boxFinderPacson,
          result: result.pacson,
          articleIdFor: _articleIdFor,
          onOpenProduct: _openProduct,
          onPrimary: _openHit,
        ),
      ],
    );
  }
}

class _SupplierSection extends StatelessWidget {
  const _SupplierSection({
    required this.title,
    required this.result,
    required this.articleIdFor,
    required this.onOpenProduct,
    required this.onPrimary,
  });

  final String title;
  final BoxFinderSupplierResult result;
  final String? Function(BoxFinderCandidate) articleIdFor;
  final Future<void> Function(String url) onOpenProduct;
  final void Function(BoxFinderCandidate hit) onPrimary;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        if (result.error != null) ...[
          const SizedBox(height: 4),
          Text(
            result.error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        if (result.candidates.isEmpty && result.error == null)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(StringsSv.boxFinderNoResults),
          ),
        ...result.candidates.map(
          (hit) => Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _HitCard(
              hit: hit,
              inCatalog: articleIdFor(hit) != null,
              onOpenProduct: () => onOpenProduct(hit.productUrl),
              onPrimary: () => onPrimary(hit),
            ),
          ),
        ),
      ],
    );
  }
}

class _HitCard extends StatelessWidget {
  const _HitCard({
    required this.hit,
    required this.inCatalog,
    required this.onOpenProduct,
    required this.onPrimary,
  });

  final BoxFinderCandidate hit;
  final bool inCatalog;
  final VoidCallback onOpenProduct;
  final VoidCallback onPrimary;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    hit.supplier.labelSv,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                if (hit.isTooSmall)
                  Chip(
                    label: Text(StringsSv.boxFinderTooSmall),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            Text(hit.sku, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(
              hit.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              hit.dimensions.label,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 4),
            Text(
              formatPriceExVatLabel(
                unitPriceExVat: hit.unitPriceExVat,
                priceUnitLabel: hit.priceUnitLabel,
              ),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: onOpenProduct,
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: const Text(StringsSv.openProductPage),
                ),
                FilledButton(
                  onPressed: onPrimary,
                  child: Text(
                    inCatalog ? StringsSv.boxFinderInCatalog : StringsSv.addArticle,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
