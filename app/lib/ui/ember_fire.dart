import 'dart:math';

import 'package:flutter/material.dart';

import '../theme.dart';

/// The fire, sitting on its own bed of glowing embers (Allysa's ask:
/// "glowing embers under the fire"). A handful of tiny coals pulse and
/// breathe beneath the flame icon — slow and warm, never busy. Layout is
/// seeded, so the bed looks the same every launch; only the glow moves.
class EmberFire extends StatefulWidget {
  const EmberFire({
    super.key,
    this.size = 24,
    this.color = EPalette.glow,
  });

  /// Icon size — the whole widget scales from it.
  final double size;

  final Color color;

  /// Widget tests can't `pumpAndSettle` past a repeating animation; flip
  /// this there to render the bed as a still frame. Also how reduced-motion
  /// renders.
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
      width: s * 1.7,
      height: s * 1.26,
      child: AnimatedBuilder(
        animation: _breath,
        builder: (context, child) => CustomPaint(
          painter: _EmberBedPainter(t: _breath.value, iconSize: s),
          child: child,
        ),
        child: Align(
          alignment: Alignment.topCenter,
          child: Icon(Icons.local_fire_department,
              color: widget.color, size: s),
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

// Seeded once: the same bed of coals every launch, only the glow breathes.
final List<_EmberSpec> _emberSpecs = () {
  final rnd = Random(11);
  return List.generate(9, (_) {
    return _EmberSpec(
      dx: 0.08 + rnd.nextDouble() * 0.84,
      dy: rnd.nextDouble(),
      radius: 0.045 + rnd.nextDouble() * 0.055,
      phase: rnd.nextDouble(),
      cycles: 2 + rnd.nextInt(3),
      warmth: rnd.nextDouble(),
    );
  });
}();

class _EmberBedPainter extends CustomPainter {
  const _EmberBedPainter({required this.t, required this.iconSize});

  final double t; // 0..1, one full breath loop
  final double iconSize;

  @override
  void paint(Canvas canvas, Size size) {
    // The bed band hugs the icon's base so the coals sit *under* the fire.
    final bandTop = iconSize * 0.88;
    final bandHeight = size.height - bandTop;

    // Ambient warmth: one wide, soft glow the whole bed breathes with.
    final ambient = 0.10 + 0.06 * (0.5 + 0.5 * sin(2 * pi * t));
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, bandTop + bandHeight * 0.55),
        width: size.width * 0.94,
        height: bandHeight * 1.5,
      ),
      Paint()
        ..color = EPalette.emberDeep.withValues(alpha: ambient)
        ..maskFilter =
            MaskFilter.blur(BlurStyle.normal, iconSize * 0.22),
    );

    for (final e in _emberSpecs) {
      final pulse =
          0.5 + 0.5 * sin(2 * pi * (t * e.cycles + e.phase));
      final alpha = 0.25 + 0.65 * pulse;
      final color =
          Color.lerp(EPalette.ember, EPalette.glow, e.warmth)!;
      final center = Offset(
        size.width * e.dx,
        bandTop +
            bandHeight * (0.25 + 0.55 * e.dy) -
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

  @override
  bool shouldRepaint(_EmberBedPainter old) =>
      old.t != t || old.iconSize != iconSize;
}
