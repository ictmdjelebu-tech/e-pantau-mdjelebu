// Clay Bottom Navigation - floating navy capsule with a blue pill that slides
// to the active tab ("Kaca Biru" direction). Max 5 items.

import 'package:flutter/material.dart';
import '../theme/clay_theme.dart';
import 'motion.dart';

class ClayBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<ClayNavItem> items;
  final double height;
  final EdgeInsetsGeometry margin;

  const ClayBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.height = ClaySpacing.bottomNavHeight,
    this.margin = const EdgeInsets.fromLTRB(14, 6, 14, 12),
  });

  @override
  Widget build(BuildContext context) {
    final n = items.length;
    final index = currentIndex.clamp(0, n - 1);
    final reduced = Motion.reduced(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: margin,
        child: Container(
          height: height,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: ClayColors.navSurface,
            borderRadius: BorderRadius.circular(ClayRadius.nav),
            border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
            boxShadow: ClayShadows.floating,
          ),
          child: Stack(
            children: [
              AnimatedAlign(
                alignment: Alignment(n == 1 ? 0 : -1 + 2 * index / (n - 1), 0),
                duration: reduced ? Duration.zero : Motion.nav,
                curve: Motion.emphasized,
                child: FractionallySizedBox(
                  widthFactor: 1 / n,
                  heightFactor: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: ClayGradients.navPill,
                      borderRadius: BorderRadius.circular(ClayRadius.nav - 6),
                      boxShadow: const [BoxShadow(color: Color(0x8C0EA5E9), blurRadius: 16, spreadRadius: -6, offset: Offset(0, 6))],
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < n; i++)
                    Expanded(child: _NavButton(item: items[i], selected: i == index, onTap: () => onTap(i))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final ClayNavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _NavButton({required this.item, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : ClayColors.textOnDarkMuted;
    final reduced = Motion.reduced(context);
    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ClayRadius.nav - 6),
        splashColor: Colors.white.withValues(alpha: 0.08),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.08 : 1,
              duration: reduced ? Duration.zero : Motion.medium,
              curve: Motion.spring,
              child: Icon(selected ? item.activeIcon : item.icon, color: color, size: 24),
            ),
            const SizedBox(height: 3),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: AnimatedDefaultTextStyle(
                  duration: reduced ? Duration.zero : Motion.medium,
                  style: ClayTypography.navLabel.copyWith(color: color, fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
                  child: Text(item.label, maxLines: 1),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ClayNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const ClayNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}
