// Clay App Bar - plain navy app bar matching ClayHeaderBanner (title only).

import 'package:flutter/material.dart';
import '../theme/clay_theme.dart';
import 'clay_header_banner.dart';

class ClayAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool centerTitle;
  final double height;
  final EdgeInsetsGeometry padding;

  const ClayAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.centerTitle = false,
    this.height = 68,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  @override
  Size get preferredSize => const Size.fromHeight(72);

  @override
  Widget build(BuildContext context) {
    return ClayHeaderBanner(title: title, actions: actions, leading: leading);
  }
}

/// Sliver variant with the same navy styling.
class ClaySliverAppBar extends StatelessWidget {
  final String title;
  final List<Widget>? actions;
  final bool floating;

  const ClaySliverAppBar({
    super.key,
    required this.title,
    this.actions,
    this.floating = true,
  });

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      floating: floating,
      pinned: false,
      snap: false,
      elevation: 0,
      backgroundColor: ClayColors.heroBanner,
      foregroundColor: Colors.white,
      title: Text(title),
      actions: actions,
      bottom: const PreferredSize(preferredSize: Size.fromHeight(4), child: BrandStripe()),
    );
  }
}
