import 'package:flutter/material.dart';

import 'bauhaus_theme.dart';

/// 2 px röd toppkant som på bauhaus.se.
class BauhausTopStripe extends StatelessWidget {
  const BauhausTopStripe({super.key});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: BauhausColors.redBorder,
      child: SizedBox(height: 2, width: double.infinity),
    );
  }
}

/// Gult statusband (pågående inventering m.m.).
class BauhausAlertBand extends StatelessWidget {
  const BauhausAlertBand({
    super.key,
    required this.text,
    this.icon,
  });

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: BauhausColors.ink,
          fontWeight: FontWeight.w600,
        );
    return Material(
      color: BauhausColors.yellow,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: BauhausColors.ink),
              const SizedBox(width: 8),
            ],
            Expanded(child: Text(text, style: style)),
          ],
        ),
      ),
    );
  }
}
