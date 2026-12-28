// Clay Card - white surface with a hairline border; tappable cards get ink ripple.

import 'package:flutter/material.dart';
import '../theme/clay_theme.dart';
import 'motion.dart';

class ClayCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double borderRadius;
  final Color color;
  final VoidCallback? onTap;
  final Border? border;

  /// Optional coloured stripe on the leading edge (e.g. a status colour).
  final BorderSide? leftAccentBorder;
  final String? semanticLabel;

  /// Soft shadow, for cards that float over the hero header.
  final bool raised;

  const ClayCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(ClaySpacing.cardPadding),
    this.margin = const EdgeInsets.only(bottom: 12),
    this.borderRadius = ClayRadius.card,
    this.color = ClayColors.cardSurface,
    this.onTap,
    this.border,
    this.leftAccentBorder,
    this.semanticLabel,
    this.raised = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final side = border?.top ?? const BorderSide(color: ClayColors.borderColor);

    Widget content = Padding(padding: padding, child: child);
    if (leftAccentBorder != null) {
      content = IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: leftAccentBorder!.width.clamp(4, 8).toDouble(), color: leftAccentBorder!.color),
            Expanded(child: content),
          ],
        ),
      );
    }

    Widget card = Material(
      color: color,
      shape: RoundedRectangleBorder(borderRadius: radius, side: raised ? BorderSide.none : side),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : InkWell(
              onTap: onTap,
              splashColor: ClayColors.primaryAccent.withValues(alpha: 0.08),
              highlightColor: ClayColors.primaryAccent.withValues(alpha: 0.04),
              child: content,
            ),
    );

    if (raised) {
      card = DecoratedBox(
        decoration: BoxDecoration(borderRadius: radius, boxShadow: ClayShadows.overlap),
        child: card,
      );
    }

    return Padding(
      padding: margin,
      child: onTap == null
          ? card
          : Semantics(
              label: semanticLabel,
              button: true,
              child: Pressable(child: card),
            ),
    );
  }
}
