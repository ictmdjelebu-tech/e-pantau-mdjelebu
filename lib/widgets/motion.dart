// Motion system for e-PANTAU MDJ (design-system/e-pantau-mdj/MASTER.md, "Motion").
//
// Every animation has a job: show where content comes from (Reveal), confirm a
// touch (Pressable), or draw the eye to a number (CountUp, ProgressRing, GrowBar).
// All of it becomes instant when the OS "remove animations" setting is on.

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../theme/clay_theme.dart';

class Motion {
  static const Duration press = Duration(milliseconds: 90);
  static const Duration release = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 300);
  static const Duration entrance = Duration(milliseconds: 450);
  static const Duration stagger = Duration(milliseconds: 60);
  static const Duration count = Duration(milliseconds: 800);
  static const Duration ring = Duration(milliseconds: 1000);
  static const Duration nav = Duration(milliseconds: 380);

  static const Curve emphasized = Curves.easeOutCubic;
  static const Curve spring = Curves.easeOutBack;

  /// Looping, decorative animations (header glow, pulse, shimmer).
  /// The screenshot harness turns this off so `pumpAndSettle` can finish.
  static bool ambient = true;

  static bool reduced(BuildContext context) => MediaQuery.maybeOf(context)?.disableAnimations ?? false;
}

/// Scales its child to 97% while a finger is down. Wrap tappable cards and tiles.
class Pressable extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final double scale;

  const Pressable({super.key, required this.child, this.enabled = true, this.scale = 0.97});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  Offset? _origin;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || Motion.reduced(context)) return widget.child;
    return Listener(
      onPointerDown: (e) {
        _origin = e.position;
        _set(true);
      },
      // A scroll gesture is not a press: release as soon as the finger travels.
      onPointerMove: (e) {
        if (_origin != null && (e.position - _origin!).distance > 10) _set(false);
      },
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: _down ? Motion.press : Motion.release,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Fades and lifts its child into place, [index] x 60 ms after it first builds.
class Reveal extends StatefulWidget {
  final Widget child;
  final int index;
  final double offset;

  const Reveal({super.key, required this.child, this.index = 0, this.offset = 16});

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Motion.entrance);
  late final Animation<double> _a = CurvedAnimation(parent: _c, curve: Motion.emphasized);
  Timer? _timer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (Motion.reduced(context)) {
      _c.value = 1;
      return;
    }
    final delay = Motion.stagger * math.min(widget.index, 10) + const Duration(milliseconds: 40);
    _timer = Timer(delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _a,
      child: AnimatedBuilder(
        animation: _a,
        builder: (context, child) => Transform.translate(offset: Offset(0, (1 - _a.value) * widget.offset), child: child),
        child: widget.child,
      ),
    );
  }
}

/// Wraps each child in a [Reveal] with increasing delay.
List<Widget> staggered(List<Widget> children, {int startIndex = 0}) => [
      for (var i = 0; i < children.length; i++) Reveal(index: startIndex + i, child: children[i]),
    ];

/// Number that rolls up to [value]. Non-numeric values (e.g. "–") render as-is.
class CountUp extends StatelessWidget {
  final String value;
  final TextStyle? style;
  final String suffix;
  final int decimals;

  const CountUp(this.value, {super.key, this.style, this.suffix = '', this.decimals = 0});

  @override
  Widget build(BuildContext context) {
    final n = double.tryParse(value);
    if (n == null || Motion.reduced(context)) return Text('$value$suffix', style: style);
    return Semantics(
      label: '$value$suffix',
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: n),
        duration: Motion.count,
        curve: Curves.easeOutQuart,
        builder: (context, v, _) => Text('${v.toStringAsFixed(decimals)}$suffix', style: style),
      ),
    );
  }
}

/// Thin bar that grows from the left edge on first build.
class GrowBar extends StatelessWidget {
  final Color color;
  final double height;
  final double fraction;
  final BorderRadius? radius;

  const GrowBar({super.key, required this.color, this.height = 3, this.fraction = 1, this.radius});

  @override
  Widget build(BuildContext context) {
    final bar = FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: fraction.clamp(0, 1).toDouble(),
      child: Container(height: height, decoration: BoxDecoration(color: color, borderRadius: radius)),
    );
    if (Motion.reduced(context)) return bar;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.ring,
      curve: Motion.emphasized,
      builder: (context, v, child) => Transform(
        alignment: Alignment.centerLeft,
        transform: Matrix4.diagonal3Values(v, 1, 1),
        child: child,
      ),
      child: bar,
    );
  }
}

/// Circular progress that draws itself from 0 to [value] (0..1).
class ProgressRing extends StatelessWidget {
  final double value;
  final double size;
  final double stroke;
  final Color color;
  final Color track;
  final Widget? center;

  const ProgressRing({
    super.key,
    required this.value,
    this.size = 104,
    this.stroke = 9,
    this.color = ClayColors.primaryAccent,
    this.track = const Color(0xFFE2E8F0),
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    final target = value.clamp(0, 1).toDouble();
    Widget ring(double v) => CustomPaint(
          painter: _RingPainter(v, stroke, color, track),
          child: SizedBox.square(dimension: size, child: Center(child: center)),
        );
    if (Motion.reduced(context)) return ring(target);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: target),
      duration: Motion.ring,
      curve: Motion.emphasized,
      builder: (context, v, _) => ring(v),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double v;
  final double stroke;
  final Color color;
  final Color track;
  _RingPainter(this.v, this.stroke, this.color, this.track);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(r, 0, math.pi * 2, false, base);
    if (v <= 0) return;
    final fg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, fg);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.v != v || old.color != color || old.track != track;
}

/// Soft expanding ring behind an icon tile. Used for "action needed" states.
class PulseHalo extends StatefulWidget {
  final Widget child;
  final Color color;
  final double radius;
  final bool active;

  const PulseHalo({super.key, required this.child, required this.color, this.radius = 14, this.active = true});

  @override
  State<PulseHalo> createState() => _PulseHaloState();
}

class _PulseHaloState extends State<PulseHalo> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(PulseHalo old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final run = widget.active && Motion.ambient && !Motion.reduced(context);
    if (run && !_c.isAnimating) {
      _c.repeat();
    } else if (!run && _c.isAnimating) {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              if (!_c.isAnimating) return const SizedBox.shrink();
              final t = Curves.easeOut.transform(_c.value);
              return Transform.scale(
                scale: 1 + 0.6 * t,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(widget.radius),
                    border: Border.all(color: widget.color.withValues(alpha: 0.55 * (1 - t)), width: 2),
                  ),
                ),
              );
            },
          ),
        ),
        widget.child,
      ],
    );
  }
}

/// Grey placeholder block that shimmers while content loads.
class SkeletonBox extends StatelessWidget {
  final double height;
  final double? width;
  final double radius;

  const SkeletonBox({super.key, required this.height, this.width, this.radius = ClayRadius.card});

  @override
  Widget build(BuildContext context) {
    final box = Container(
      height: height,
      width: width,
      decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(radius)),
    );
    if (!Motion.ambient || Motion.reduced(context)) return box;
    return Shimmer.fromColors(baseColor: const Color(0xFFE2E8F0), highlightColor: const Color(0xFFF8FAFC), child: box);
  }
}

/// Loading placeholder shaped like a list of task cards.
class SkeletonList extends StatelessWidget {
  final int count;
  final double itemHeight;

  const SkeletonList({super.key, this.count = 3, this.itemHeight = 92});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Sedang dimuatkan',
      child: Column(
        children: [
          for (var i = 0; i < count; i++)
            Padding(padding: const EdgeInsets.only(bottom: 10), child: SkeletonBox(height: itemHeight)),
        ],
      ),
    );
  }
}
