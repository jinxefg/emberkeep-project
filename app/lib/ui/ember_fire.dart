import 'dart:math';

import 'package:flutter/material.dart';

import '../theme.dart';

/// The hearth — Emberkeep's fire, drawn as one living thing (Allysa's ask:
/// the old Material icon over dots read "tiny and plain"). Three nested
/// flame tongues sway and flicker over a bed of pulsing coals, with a few
/// sparks drifting up the flame's edge. This is the same fire as the app
/// icon — the logo, alive.
///
/// Layout is seeded so the bed and sparks look the same every launch; only
/// the glow and sway move. Slow on purpose: a six-second breath on a
/// seamless loop, warmth rather than motion.
class EmberFire extends StatefulWidget {
  const EmberFire({
    super.key,
    this.size = 24,
    this.color = EPalette.glow,
  });

  /// Nominal flame size — the whole hearth scales from it.
  final double size;

  /// Dominant hue. [EPalette.glow] is the bright hearth; pass
  /// [EPalette.emberDeep] for a banked, quieter fire.
  final Color color;

  /// Widget tests can't `pumpAndSettle` past a repeating animation; flip
  /// this there to render the hearth as a still frame. Also how
  /// reduced-motion renders.
  static bool debugDisableAnimation = false;

  @override
  State<EmberFire> createState() => _EmberFireState();
}

class _EmberFireState extends State<EmberFire>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = EmberFire.debugDisableAnimation ||
        MediaQuery.maybeDisableAnimationsOf(context) == true;
    if (still) {
      _breath.stop();
      _breath.value = 0.35;
    } else if (!_breath.isAnimating) {
      _breath.repeat();
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s * 1.9,
      height: s * 1.52,
      child: AnimatedBuilder(
        animation: _breath,
        builder: (context, _) => CustomPaint(
          painter: _HearthPainter(
            t: _breath.value,
            iconSize: s,
            hue: widget.color,
          ),
        ),
      ),
    );
  }
}

class _EmberSpec {
  const _EmberSpec({
    required this.dx,
    required this.dy,
    required this.radius,
    required this.phase,
    required this.cycles,
    required this.warmth,
  });

  final double dx; // 0..1 across the bed
  final double dy; // 0..1 within the bed band
  final double radius; // fraction of icon size
  final double phase; // 0..1 pulse offset
  final int cycles; // pulses per loop — integer keeps the loop seamless
  final double warmth; // 0 = terracotta ember, 1 = amber glow
}

class _SparkSpec {
  const _SparkSpec({
    required this.dx,
    required this.phase,
    required this.cycles,
    required this.drift,
  });

  final double dx; // -1..1 offset from the flame's centerline
  final double phase; // 0..1 rise offset
  final int cycles; // rises per loop — integer keeps the loop seamless
  final double drift; // sideways wobble strength
}

// Seeded once: the same hearth every launch, only the fire moves.
final List<_EmberSpec> _emberSpecs = () {
  final rnd = Random(11);
  return List.generate(9, (_) {
    return _EmberSpec(
      dx: 0.08 + rnd.nextDouble() * 0.84,
      dy: rnd.nextDouble(),
      radius: 0.05 + rnd.nextDouble() * 0.06,
      phase: rnd.nextDouble(),
      cycles: 2 + rnd.nextInt(3),
      warmth: rnd.nextDouble(),
    );
  });
}();

final List<_SparkSpec> _sparkSpecs = () {
  final rnd = Random(7);
  return List.generate(4, (_) {
    return _SparkSpec(
      dx: -0.9 + rnd.nextDouble() * 1.8,
      phase: rnd.nextDouble(),
      cycles: 1 + rnd.nextInt(2),
      drift: 0.4 + rnd.nextDouble() * 0.6,
    );
  });
}();

class _HearthPainter extends CustomPainter {
  const _HearthPainter({
    required this.t,
    required this.iconSize,
    required this.hue,
  });

  final double t; // 0..1, one full breath loop
  final double iconSize;
  final Color hue;

  @override
  void paint(Canvas canvas, Size size) {
    final s = iconSize;
    final cx = size.width / 2;
    final baseY = size.height - s * 0.22; // the flame roots into the bed
    final bandTop = baseY - s * 0.10;
    final bandHeight = size.height - bandTop;

    // Ambient warmth: one wide, soft glow the whole hearth breathes with.
    final ambient = 0.12 + 0.06 * (0.5 + 0.5 * sin(2 * pi * t));
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, baseY + s * 0.06),
        width: size.width * 0.96,
        height: s * 0.55,
      ),
      Paint()
        ..color = EPalette.emberDeep.withValues(alpha: ambient)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.24),
    );

    _paintBed(canvas, size, bandTop, bandHeight);
    _paintFlame(canvas, cx, baseY);
    _paintSparks(canvas, cx, baseY);
  }

  void _paintBed(Canvas canvas, Size size, double bandTop, double bandHeight) {
    for (final e in _emberSpecs) {
      final pulse = 0.5 + 0.5 * sin(2 * pi * (t * e.cycles + e.phase));
      final alpha = 0.25 + 0.65 * pulse;
      final color = Color.lerp(EPalette.ember, EPalette.glow, e.warmth)!;
      final center = Offset(
        size.width * e.dx,
        bandTop +
            bandHeight * (0.25 + 0.5 * e.dy) -
            // the faintest lift as an ember brightens — heat rising
            iconSize * 0.02 * pulse,
      );
      final r = iconSize * e.radius * (0.85 + 0.35 * pulse);

      // Halo first, then the bright core on top of it.
      canvas.drawCircle(
        center,
        r * 2.1,
        Paint()
          ..color = color.withValues(alpha: alpha * 0.35)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 1.6),
      );
      canvas.drawCircle(
        center,
        r,
        Paint()..color = color.withValues(alpha: alpha),
      );
    }
  }

  void _paintFlame(Canvas canvas, double cx, double baseY) {
    final s = iconSize;
    // Integer cycle counts keep the six-second loop seamless.
    final sway = sin(2 * pi * (3 * t)) * s * 0.05;
    final breathe = 1 + 0.05 * sin(2 * pi * (5 * t) + 0.9);

    // Layer hues lean toward the widget's hue so a banked fire
    // (emberDeep) dims the whole flame, not just one tongue.
    final outer = Color.lerp(EPalette.emberDeep, hue, 0.30)!;
    final mid = Color.lerp(EPalette.ember, hue, 0.35)!;
    final inner = Color.lerp(EPalette.glow, hue, 0.25)!;

    Path tongue(double scale, double swayShift) {
      final h = s * 1.14 * scale * breathe;
      final w = s * 0.40 * scale;
      final sx = sway * (0.6 + swayShift); // upper flame sways more
      return Path()
        ..moveTo(cx - w, baseY)
        ..quadraticBezierTo(
            cx - w * 0.95, baseY - h * 0.52, cx + sx * 0.5 - w * 0.20, baseY - h * 0.72)
        ..quadraticBezierTo(cx + sx - w * 0.04, baseY - h * 0.88, cx + sx, baseY - h)
        ..quadraticBezierTo(cx + sx + w * 0.30, baseY - h * 0.70, cx + w * 0.62, baseY - h * 0.42)
        ..quadraticBezierTo(cx + w * 1.04, baseY - h * 0.16, cx + w, baseY)
        ..quadraticBezierTo(cx, baseY + w * 0.55, cx - w, baseY)
        ..close();
    }

    // A soft halo behind everything, then the tongues, hot toward the core.
    canvas.drawPath(
      tongue(1.06, 0.0),
      Paint()
        ..color = inner.withValues(alpha: 0.30)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.16),
    );
    canvas.drawPath(tongue(1.0, 0.0), Paint()..color = outer);
    canvas.drawPath(tongue(0.70, 0.25), Paint()..color = mid);
    canvas.drawPath(tongue(0.44, 0.5), Paint()..color = inner);
    canvas.drawPath(
        tongue(0.22, 0.7), Paint()..color = EPalette.flameCore);
  }

  void _paintSparks(Canvas canvas, double cx, double baseY) {
    final s = iconSize;
    for (final k in _sparkSpecs) {
      final u = (t * k.cycles + k.phase) % 1.0; // 0 at the bed, 1 burnt out
      final fade = sin(pi * u); // in and out, never popping
      final x = cx +
          k.dx * s * 0.34 +
          sin(2 * pi * (2 * u)) * s * 0.06 * k.drift;
      final y = baseY - s * (0.35 + 1.05 * u);
      final r = s * 0.035 * (1 - 0.45 * u);
      final color = Color.lerp(EPalette.glow, EPalette.flameCore, u)!;

      canvas.drawCircle(
        Offset(x, y),
        r * 1.9,
        Paint()
          ..color = color.withValues(alpha: fade * 0.30)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 1.4),
      );
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()..color = color.withValues(alpha: fade * 0.85),
      );
    }
  }

  @override
  bool shouldRepaint(_HearthPainter old) =>
      old.t != t || old.iconSize != iconSize || old.hue != hue;
}
