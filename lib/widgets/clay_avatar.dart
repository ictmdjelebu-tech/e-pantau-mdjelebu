// Clay Avatar - Circular user avatar with rose warm design

import 'package:flutter/material.dart';
import '../theme/clay_theme.dart';

class ClayAvatar extends StatelessWidget {
  final double size;
  final String? name;
  final String? imageUrl;
  final Color backgroundColor;
  final Color textColor;
  final VoidCallback? onTap;

  const ClayAvatar({
    super.key,
    this.size = 56,
    this.name,
    this.imageUrl,
    this.backgroundColor = ClayColors.primaryAccent,
    this.textColor = Colors.white,
    this.onTap,
  });

  String get _initials {
    if (name == null || name!.isEmpty) return '?';
    final parts = name!.trim().split(' ');
    if (parts.length > 1) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final child = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
        image: imageUrl != null && imageUrl!.isNotEmpty
            ? DecorationImage(
                image: NetworkImage(imageUrl!),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: imageUrl == null || imageUrl!.isEmpty
          ? Center(
              child: Text(
                _initials,
                style: TextStyle(
                  fontSize: size * 0.35,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
            )
          : null,
    );

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: child);
    }
    return child;
  }
}
