import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/article_repository.dart';
import '../../domain/article_limits.dart';
import '../../domain/inventory_math.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';

/// Ändrar artikelns mål direkt från listan, utan att gå in i artikeln.
Future<void> showTargetEditor(
  BuildContext context,
  WidgetRef ref,
  ArticleView view,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final value = await showDialog<double>(
    context: context,
    builder: (_) => _TargetDialog(
      initial: view.article.targetQuantity,
      unitLabel: view.unit.labelSvPlural,
    ),
  );
  if (value == null) return;

  await ref.read(articleRepositoryProvider).setTarget(view.article.id, value);
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        '${StringsSv.targetSaved}: ${formatQuantity(value, view.unit)}',
      ),
    ),
  );
}

class _TargetDialog extends StatefulWidget {
  const _TargetDialog({required this.initial, required this.unitLabel});

  final double initial;
  final String unitLabel;

  @override
  State<_TargetDialog> createState() => _TargetDialogState();
}

class _TargetDialogState extends State<_TargetDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: _formatInitial(widget.initial),
  );
  String? _error;

  static String _formatInitial(double value) {
    if (value == value.roundToDouble()) return value.round().toString();
    return value.toString().replaceAll('.', ',');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _error = StringsSv.targetRequired);
      return;
    }
    final parsed = parseQuantityInput(text);
    final error = parsed == null
        ? StringsSv.invalidNumber
        : validateTargetQuantity(parsed);
    if (parsed == null || error != null) {
      setState(() => _error = error ?? StringsSv.invalidNumber);
      return;
    }
    Navigator.of(context).pop(parsed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(StringsSv.targetQuantity),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          labelText: StringsSv.target,
          suffixText: widget.unitLabel,
          errorText: _error,
        ),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(StringsSv.cancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text(StringsSv.save),
        ),
      ],
    );
  }
}
