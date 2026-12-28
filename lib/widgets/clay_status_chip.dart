// Clay Status Chip - small pill with optional icon.

import 'package:flutter/material.dart';
import '../theme/clay_theme.dart';

class ClayStatusChip extends StatelessWidget {
  final String label;
  final Color? backgroundColor;
  final Color? textColor;
  final Color? borderColor;
  final IconData? icon;

  const ClayStatusChip({
    super.key,
    required this.label,
    this.backgroundColor,
    this.textColor,
    this.borderColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = backgroundColor ?? ClayColors.badgeBackground;
    final txtColor = textColor ?? ClayColors.badgeText;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(ClayRadius.chip),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: txtColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: ClayTypography.metadata.copyWith(color: txtColor, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
