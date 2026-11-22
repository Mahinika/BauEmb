import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/database.dart';
import '../../domain/article_search.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';

/// Redigerar artikelns hyllplats, som är första raden i anteckningen. Resten av
/// anteckningen behålls, så noteringar inte försvinner när hyllan ändras.
Future<void> showLocationEditor(
  BuildContext context,
  WidgetRef ref,
  Article article,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final value = await showDialog<String>(
    context: context,
    builder: (_) => _LocationDialog(initial: articleLocation(article.notes)),
  );
  if (value == null) return;

  final notes = notesWithLocation(notes: article.notes, location: value);
  await ref.read(articleRepositoryProvider).setNotes(article.id, notes);
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        notes == null ? StringsSv.locationCleared : StringsSv.locationSaved,
      ),
    ),
  );
}

class _LocationDialog extends StatefulWidget {
  const _LocationDialog({this.initial});

  final String? initial;

  @override
  State<_LocationDialog> createState() => _LocationDialogState();
}

class _LocationDialogState extends State<_LocationDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial ?? '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(StringsSv.locationTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: StringsSv.locationLabel,
          hintText: StringsSv.locationHint,
        ),
        onSubmitted: (text) => Navigator.of(context).pop(text.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(''),
          child: const Text(StringsSv.delete),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(StringsSv.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text(StringsSv.save),
        ),
      ],
    );
  }
}
