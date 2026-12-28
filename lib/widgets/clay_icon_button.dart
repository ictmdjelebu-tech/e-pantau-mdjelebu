// Clay Icon Button - tinted circular icon button, always a 48x48 touch target.

import 'package:flutter/material.dart';
import '../theme/clay_theme.dart';

class ClayIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final double size;
  final Color iconColor;
  final Color backgroundColor;
  final String? semanticLabel;

  const ClayIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.size = 40,
    this.iconColor = ClayColors.primaryAccent,
    this.backgroundColor = ClayColors.iconBackground,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: semanticLabel,
      icon: Icon(icon, size: (size * 0.5).clamp(18, 28).toDouble()),
      color: iconColor,
      style: IconButton.styleFrom(
        backgroundColor: backgroundColor,
        fixedSize: Size.square(size),
        minimumSize: const Size(48, 48),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    );
  }
}
