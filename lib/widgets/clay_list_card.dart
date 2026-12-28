// Clay List Card - icon + title + subtitle row used on management lists.

import 'package:flutter/material.dart';
import '../theme/clay_theme.dart';
import 'clay_card.dart';

class ClayListCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  const ClayListCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      onTap: onTap,
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      semanticLabel: '$title. $subtitle',
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: ClayColors.iconBackground,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: ClayColors.primaryAccent, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: ClayTypography.cardTitle),
                const SizedBox(height: 2),
                Text(subtitle, style: ClayTypography.cardSubtitle),
              ],
            ),
          ),
          if (trailing != null)
            trailing!
          else if (onTap != null)
            const Icon(Icons.chevron_right, color: ClayColors.textMuted, size: 22),
        ],
      ),
    );
  }
}
