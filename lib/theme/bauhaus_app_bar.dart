import 'package:flutter/material.dart';

import 'bauhaus_chrome.dart';
import 'bauhaus_theme.dart';

/// Vit appbar med 2 px röd toppkant som på bauhaus.se.
class BauhausAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BauhausAppBar({
    super.key,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.title,
    this.actions,
    this.bottom,
  });

  final Widget? leading;
  final bool automaticallyImplyLeading;
  final Widget? title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;

  static const _topStripeHeight = 2.0;

  @override
  Size get preferredSize {
    var height = _topStripeHeight + kToolbarHeight;
    if (bottom != null) {
      height += bottom!.preferredSize.height;
    }
    return Size.fromHeight(height);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const BauhausTopStripe(),
        AppBar(
          leading: leading,
          automaticallyImplyLeading: automaticallyImplyLeading,
          title: title,
          actions: actions,
          bottom: bottom,
          shape: const Border(
            bottom: BorderSide(color: BauhausColors.divider, width: 1),
          ),
        ),
      ],
    );
  }
}
