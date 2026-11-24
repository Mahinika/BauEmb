import 'package:flutter/material.dart';

import '../domain/inventory_status.dart';
import '../data/user_message.dart';
import '../strings_sv.dart';
import 'bauhaus_theme.dart';
import 'stock_status_ui.dart';

class BauhausEmptyState extends StatelessWidget {
  const BauhausEmptyState({
    super.key,
    this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData? icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    // Rullningsbart: på en liten skärm (eller med stora textstorlekar) får
    // tomtillståndet inte svämma över – det ska gå att scrolla i stället.
    final content = Padding(
      padding: const EdgeInsets.all(BauhausSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 48, color: BauhausColors.muted),
            const SizedBox(height: BauhausSpacing.md),
          ],
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          if (message != null) ...[
            const SizedBox(height: BauhausSpacing.sm),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: BauhausColors.muted,
                  ),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: BauhausSpacing.lg),
            action!,
          ],
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(child: content),
        ),
      ),
    );
  }
}

class BauhausErrorState extends StatelessWidget {
  const BauhausErrorState({
    super.key,
    required this.error,
    this.onRetry,
  });

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(BauhausSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(userMessage(error), textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: BauhausSpacing.lg),
              FilledButton(
                onPressed: onRetry,
                child: const Text(StringsSv.tryAgain),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class BauhausSection extends StatelessWidget {
  const BauhausSection({
    super.key,
    this.title,
    required this.child,
  });

  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null) ...[
          Text(
            title!,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: BauhausSpacing.sm),
        ],
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: BauhausColors.divider),
            borderRadius: BauhausRadius.sm,
          ),
          child: child,
        ),
      ],
    );
  }
}

class BauhausInfoRow extends StatelessWidget {
  const BauhausInfoRow({
    super.key,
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
        padding: const EdgeInsets.symmetric(
          horizontal: BauhausSpacing.md,
          vertical: 10,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: labelStyle),
            const SizedBox(height: BauhausSpacing.xs),
            Text(value, style: Theme.of(context).textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}

class StatusIndicator extends StatelessWidget {
  const StatusIndicator({
    super.key,
    required this.status,
    this.width = 4,
  });

  final StockStatus status;
  final double width;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: stockStatusColor(status),
      child: SizedBox(width: width),
    );
  }
}

class BauhausFilterBar extends StatelessWidget {
  const BauhausFilterBar({
    super.key,
    required this.children,
  });

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: BauhausSpacing.md,
          vertical: BauhausSpacing.sm,
        ),
        child: Row(children: children),
      ),
    );
  }
}

Future<bool?> showBauhausConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = StringsSv.delete,
  String cancelLabel = StringsSv.cancel,
  bool destructive = false,
}) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(cancelLabel),
        ),
        if (destructive)
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          )
        else
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
      ],
    ),
  );
}

class BauhausListToolbar extends StatelessWidget {
  const BauhausListToolbar({
    super.key,
    required this.children,
  });

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          BauhausSpacing.md,
          BauhausSpacing.sm,
          BauhausSpacing.md,
          BauhausSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

class BauhausStatChip extends StatelessWidget {
  const BauhausStatChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: BauhausColors.muted,
            fontWeight: FontWeight.w600,
          ),
    );
  }
}

/// Rubrik ovanför en sektion i en lista, med valfri sammanfattning till höger.
class BauhausSectionHeader extends StatelessWidget {
  const BauhausSectionHeader({
    super.key,
    required this.label,
    this.trailing,
  });

  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        BauhausSpacing.lg,
        BauhausSpacing.lg,
        BauhausSpacing.lg,
        BauhausSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: BauhausColors.ink,
                  ),
            ),
          ),
          if (trailing != null)
            Text(
              trailing!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: BauhausColors.muted,
                  ),
            ),
        ],
      ),
    );
  }
}
