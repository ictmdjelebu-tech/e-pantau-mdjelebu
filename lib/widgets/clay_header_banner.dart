// Headers: the deep-blue gradient "hero" used on every role dashboard (HeroHeader),
// the compact PreferredSize version for other pages (ClayHeaderBanner), glass
// header buttons and the MDJ red/yellow brand stripe.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/clay_theme.dart';
import 'motion.dart';

/// Thin red | yellow stripe taken from the Majlis Daerah Jelebu crest.
class BrandStripe extends StatelessWidget {
  final double height;
  final double? width;
  const BrandStripe({super.key, this.height = 4, this.width});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: width,
        child: const Row(
          children: [
            Expanded(flex: 3, child: ColoredBox(color: ClayColors.brandRed)),
            Expanded(flex: 2, child: ColoredBox(color: ClayColors.brandYellow)),
          ],
        ),
      ),
    );
  }
}

/// Navy-to-civic-blue gradient with two soft glows that drift slowly.
class HeroBackdrop extends StatefulWidget {
  final BorderRadius borderRadius;
  const HeroBackdrop({super.key, this.borderRadius = const BorderRadius.vertical(bottom: Radius.circular(ClayRadius.hero))});

  @override
  State<HeroBackdrop> createState() => _HeroBackdropState();
}

class _HeroBackdropState extends State<HeroBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 10));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.ambient && !Motion.reduced(context)) {
      if (!_c.isAnimating) _c.repeat(reverse: true);
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: ClayGradients.hero),
        child: RepaintBoundary(child: CustomPaint(painter: _GlowPainter(_c), child: const SizedBox.expand())),
      ),
    );
  }
}

class _GlowPainter extends CustomPainter {
  final Animation<double> t;
  _GlowPainter(this.t) : super(repaint: t);

  void _glow(Canvas canvas, Offset c, double r, Color color) {
    final paint = Paint()
      ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final v = Curves.easeInOut.transform(t.value);
    _glow(canvas, Offset(size.width * 0.95 - 36 * v, -10 + 30 * v), 170, const Color(0x6638BDF8));
    _glow(canvas, Offset(-20 + 40 * v, size.height * 0.8 - 24 * v), 150, const Color(0x406366F1));
  }

  @override
  bool shouldRepaint(_GlowPainter old) => false;
}

/// "AM" from "Aminah binti Yusof".
String initialsOf(String? name) {
  final parts = (name ?? '')
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty && !{'bin', 'binti', 'bt', 'b.', 'a/l', 'a/p'}.contains(p.toLowerCase()))
      .toList();
  if (parts.isEmpty) return '?';
  final first = parts.first.characters.first;
  final second = parts.length > 1 ? parts[1].characters.first : (parts.first.characters.length > 1 ? parts.first.characters.elementAt(1) : '');
  return (first + second).toUpperCase();
}

/// Dashboard header that scrolls with the page: gradient, avatar, greeting,
/// glass actions, optional glass [bottom] panel and an [overlap] card that hangs
/// over the curved bottom edge.
class HeroHeader extends StatelessWidget {
  final String title;
  final String? eyebrow;
  final String? subtitle;
  final String? avatarText;
  final VoidCallback? onAvatarTap;
  final List<Widget> actions;
  final Widget? bottom;
  final Widget? overlap;

  /// How much of [overlap] sits below the gradient.
  final double hang;

  const HeroHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.avatarText,
    this.onAvatarTap,
    this.actions = const [],
    this.bottom,
    this.overlap,
    this.hang = 44,
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Stack(
        children: [
          Positioned.fill(bottom: overlap == null ? 0 : hang, child: const HeroBackdrop()),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(ClaySpacing.md, 14, ClaySpacing.sm, 0),
                  child: Reveal(
                    offset: -10,
                    child: Row(
                      children: [
                        if (avatarText != null) ...[
                          HeroAvatar(text: avatarText!, onTap: onAvatarTap),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (eyebrow != null) Text(eyebrow!, maxLines: 1, overflow: TextOverflow.ellipsis, style: ClayTypography.heroSubtitle.copyWith(fontWeight: FontWeight.w500)),
                                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ClayTypography.heroGreeting),
                                if (subtitle != null && subtitle!.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: ClayTypography.heroSubtitle),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        ...actions,
                      ],
                    ),
                  ),
                ),
              ),
              if (bottom != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(ClaySpacing.md, ClaySpacing.md, ClaySpacing.md, 0),
                  child: Reveal(index: 1, child: bottom!),
                ),
              SizedBox(height: overlap == null ? 28 : 18),
              if (overlap != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: ClaySpacing.md),
                  child: Reveal(index: 2, child: overlap!),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Initials in a light-blue circle; opens the profile.
class HeroAvatar extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  const HeroAvatar({super.key, required this.text, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: 'Profil',
      excludeSemantics: true,
      child: Pressable(
        enabled: onTap != null,
        scale: 0.92,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(colors: [Color(0xFFE0F2FE), Color(0xFFBAE6FD)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 2),
              ),
              child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ClayColors.heroBanner)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Frosted panel for content placed on the gradient.
class GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  const GlassPanel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 22});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
      ),
      child: child,
    );
  }
}

/// Compact gradient app bar for pages that are not dashboards.
class ClayHeaderBanner extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final Widget? leading;

  const ClayHeaderBanner({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.leading,
  });

  static const double _barHeight = 68;
  static const double _stripe = 3;

  @override
  Size get preferredSize => const Size.fromHeight(_barHeight + _stripe);

  @override
  Widget build(BuildContext context) {
    final canPop = leading == null && Navigator.of(context).canPop();
    final lead = leading ??
        (canPop
            ? ClayHeaderAction(
                icon: Icons.arrow_back,
                semanticLabel: 'Kembali',
                onPressed: () => Navigator.of(context).maybePop(),
              )
            : null);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Semantics(
        header: true,
        child: DecoratedBox(
          decoration: const BoxDecoration(gradient: ClayGradients.hero),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SafeArea(
                  bottom: false,
                  child: SizedBox(
                    height: _barHeight,
                    child: Padding(
                      padding: EdgeInsets.only(left: lead == null ? ClaySpacing.md : ClaySpacing.xs, right: ClaySpacing.xs),
                      child: Row(
                        children: [
                          if (lead != null) ...[lead, const SizedBox(width: ClaySpacing.xs)],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 19, height: 1.2, fontWeight: FontWeight.w700, color: ClayColors.textOnDark),
                                ),
                                if (subtitle != null && subtitle!.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: ClayTypography.heroSubtitle),
                                ],
                              ],
                            ),
                          ),
                          if (actions != null) Row(mainAxisSize: MainAxisSize.min, children: actions!),
                        ],
                      ),
                    ),
                  ),
                ),
                const BrandStripe(height: _stripe),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Round frosted-glass icon button for the gradient header (48x48 tap target).
class ClayHeaderAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? semanticLabel;
  final Widget? badge;

  const ClayHeaderAction({
    super.key,
    required this.icon,
    this.onPressed,
    this.semanticLabel,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Pressable(
            scale: 0.9,
            child: IconButton(
              onPressed: onPressed,
              tooltip: semanticLabel,
              icon: Icon(icon, size: 22),
              color: Colors.white,
              style: IconButton.styleFrom(
                fixedSize: const Size(44, 44),
                minimumSize: const Size(44, 44),
                backgroundColor: Colors.white.withValues(alpha: 0.12),
                side: BorderSide(color: Colors.white.withValues(alpha: 0.22)),
                highlightColor: Colors.white.withValues(alpha: 0.16),
              ),
            ),
          ),
          if (badge != null) Positioned(right: 2, top: 2, child: IgnorePointer(child: badge!)),
        ],
      ),
    );
  }
}

/// Small red count badge for header actions (e.g. unread notifications).
class CountBadge extends StatelessWidget {
  final int count;
  const CountBadge(this.count, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: ClayColors.clayRed,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: ClayColors.heroBanner, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(color: Colors.white, fontSize: 11, height: 1.1, fontWeight: FontWeight.w700),
      ),
    );
  }
}
