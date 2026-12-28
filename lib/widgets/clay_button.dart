// Clay Button - primary action button (48px tall, 12px radius) with loading state.

import 'package:flutter/material.dart';
import '../theme/clay_theme.dart';

class ClayButton extends StatelessWidget {
  final String text;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color color;
  final Color textColor;
  final double height;
  final double? width;
  final bool isLoading;
  final EdgeInsetsGeometry padding;

  const ClayButton({
    super.key,
    required this.text,
    this.icon,
    this.onPressed,
    this.color = ClayColors.primaryAccent,
    this.textColor = Colors.white,
    this.height = 48,
    this.width,
    this.isLoading = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final bg = enabled || isLoading ? color : const Color(0xFFE2E8F0);
    final fg = enabled || isLoading ? textColor : ClayColors.textMuted;

    return Semantics(
      button: true,
      enabled: enabled,
      label: isLoading ? '$text, sedang diproses' : text,
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        height: height < 48 ? 48 : height,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(ClayRadius.button),
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: BorderRadius.circular(ClayRadius.button),
            splashColor: Colors.white.withValues(alpha: 0.18),
            child: Padding(
              padding: padding,
              child: Center(
                child: isLoading
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: fg),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null) ...[
                            Icon(icon, color: fg, size: 20),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Text(
                              text,
                              overflow: TextOverflow.ellipsis,
                              style: ClayTypography.button.copyWith(color: fg),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
