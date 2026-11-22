import 'package:flutter/material.dart';

import '../../domain/inventory_unit.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_theme.dart';

/// Antalsfältet som används vid inventering: − / textfält / +.
///
/// Knapparna är 48 dp så att de går att träffa med handskar, och fältet visar
/// förra räkningen som ledtråd när det är tomt.
class QuantityField extends StatefulWidget {
  const QuantityField({
    super.key,
    required this.unit,
    required this.initial,
    required this.onChanged,
    this.lastCount,
    this.focusNode,
    this.onSubmitted,
    this.autofocus = false,
  });

  final InventoryUnit unit;
  final double? initial;
  final double? lastCount;
  final ValueChanged<double?> onChanged;
  final FocusNode? focusNode;
  final VoidCallback? onSubmitted;

  /// Sant när fältet ska ha fokus direkt, t.ex. i snabbregistreringen.
  final bool autofocus;

  @override
  State<QuantityField> createState() => _QuantityFieldState();
}

class _QuantityFieldState extends State<QuantityField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _format(widget.initial));
    widget.focusNode?.addListener(_scrollIntoView);
  }

  @override
  void didUpdateWidget(QuantityField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode?.removeListener(_scrollIntoView);
      widget.focusNode?.addListener(_scrollIntoView);
    }
    // A teammate's count (or a rollback) arrives as a new `initial`. Refresh the
    // field so the sheet does not keep showing a stale number — but never while
    // this field has focus, which would fight the person typing.
    final focused = widget.focusNode?.hasFocus ?? false;
    if (!focused && widget.initial != oldWidget.initial) {
      final text = _format(widget.initial);
      if (_controller.text != text) {
        _controller.text = text;
      }
    }
  }

  @override
  void dispose() {
    widget.focusNode?.removeListener(_scrollIntoView);
    _controller.dispose();
    super.dispose();
  }

  void _scrollIntoView() {
    final node = widget.focusNode;
    if (node == null || !node.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !node.hasFocus) return;
      final target = node.context;
      if (target == null) return;
      Scrollable.ensureVisible(
        target,
        alignment: 0.25,
        duration: const Duration(milliseconds: 200),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // 48 dp träffyta: appen används med handskar i lagret.
        IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: const Icon(Icons.remove, size: 22),
          onPressed: () => _bump(-1),
        ),
        Expanded(
          child: TextField(
            controller: _controller,
            focusNode: widget.focusNode,
            autofocus: widget.autofocus,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
            textAlign: TextAlign.right,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
            decoration: InputDecoration(
              isDense: true,
              hintText: widget.lastCount == null
                  ? StringsSv.countedHint
                  : _format(widget.lastCount),
              suffixText: widget.unit.labelSv,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: BauhausSpacing.sm,
                vertical: BauhausSpacing.md,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BauhausRadius.sm,
                borderSide:
                    const BorderSide(color: BauhausColors.red, width: 2),
              ),
            ),
            onSubmitted: (_) => widget.onSubmitted?.call(),
            onChanged: (raw) {
              final trimmed = raw.trim();
              if (trimmed.isEmpty) {
                widget.onChanged(null);
                return;
              }
              final value = double.tryParse(trimmed.replaceAll(',', '.'));
              if (value == null || value < 0) return;
              widget.onChanged(value);
            },
          ),
        ),
        IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: const Icon(Icons.add, size: 22),
          onPressed: () => _bump(1),
        ),
      ],
    );
  }

  void _bump(num delta) {
    final current =
        double.tryParse(_controller.text.replaceAll(',', '.')) ??
            widget.initial ??
            widget.lastCount ??
            0;
    final next = (current + delta).clamp(0, double.infinity);
    final asDouble = next.toDouble();
    _controller.text = _format(asDouble);
    widget.onChanged(asDouble);
  }

  String _format(double? value) {
    if (value == null) return '';
    if (value == value.roundToDouble()) return value.round().toString();
    return value.toString();
  }
}
