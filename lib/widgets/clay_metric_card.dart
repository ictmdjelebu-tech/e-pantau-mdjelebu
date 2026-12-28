// Clay Metric Card - dashboard stat card with icon, value, and label.

import 'package:flutter/material.dart';
import '../theme/clay_theme.dart';
import 'clay_card.dart';
import 'motion.dart';

class ClayMetricCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color accentColor;
  final VoidCallback? onTap;

  const ClayMetricCard({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
    this.accentColor = ClayColors.primaryAccent,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      onTap: onTap,
      margin: EdgeInsets.zero,
      semanticLabel: '$label: $value',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accentColor, size: 22),
          ),
          const SizedBox(height: 12),
          CountUp(value, style: ClayTypography.statValue),
          const SizedBox(height: 2),
          Text(label, style: ClayTypography.statLabel, maxLines: 2, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}
