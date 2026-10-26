import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/catalog_import.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';

class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key});

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  bool _busy = false;
  String? _lastMessage;

  Future<void> _pickAndImport() async {
    setState(() {
      _busy = true;
      _lastMessage = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json', 'csv', 'txt'],
      );
      if (result == null || result.files.single.path == null) {
        return;
      }
      final path = result.files.single.path!;
      final content = await File(path).readAsString();
      final lower = path.toLowerCase();
      final CatalogImportResult parsed;
      if (lower.endsWith('.csv') || lower.endsWith('.txt')) {
        parsed = parseCatalogCsv(content);
      } else {
        parsed = parseCatalogJson(content);
      }

      if (parsed.errors.isNotEmpty) {
        setState(() {
          _lastMessage =
              '${StringsSv.importFailed}:\n${parsed.errors.join('\n')}';
        });
        return;
      }
      if (parsed.rows.isEmpty) {
        setState(() => _lastMessage = 'Inga rader att importera.');
        return;
      }

      final n = await ref
          .read(articleRepositoryProvider)
          .importRows(parsed.rows);
      ref.invalidate(articlesProvider);
      setState(() {
        _lastMessage = '${StringsSv.importSuccess}: $n artiklar.';
      });
    } catch (e) {
      setState(() => _lastMessage = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(StringsSv.importCatalog)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Importera JSON eller CSV. Befintliga artiklar matchas på '
              'leverantör + artikelnr och uppdateras.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'JSON: lista med objekt (samma fält som seed_catalog.json).\n'
              'CSV: kolumner supplier, sku, name, unit, targetQuantity, …',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _busy ? null : _pickAndImport,
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.folder_open),
              label: const Text(StringsSv.pickFile),
            ),
            if (_lastMessage != null) ...[
              const SizedBox(height: 24),
              Text(_lastMessage!, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}
