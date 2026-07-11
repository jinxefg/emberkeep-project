import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme.dart';

/// The hearth — Emberkeep's fire, drawn as one living thing.
///
/// Realism pass (Allysa's ask: real flames, not stylized tongues; embers
/// that read as real glowing coals). What changed from the emblem fire:
///
/// * The flame is no longer nested flat-color drops. Its silhouette is
///   sampled ([flameOutline]) with the edges themselves shimmering on
///   layered harmonics — the tip wanders, licks swell and die, and every
///   heat layer is filled with a vertical gradient (hot at the root,
///   cooling toward the tip) with the inner layers composited additively
///   so overlapping light BRIGHTENS the way fire does.
/// * The coals are no longer glowing dots. Each is an irregular charred
///   lump ([coalOutline]) — near-black crust, an internal glow breathing
///   through it, and bright cracks across the crust where the heat shows.
/// * Twice a loop a small lick detaches from the tip, rises and burns out.
///
/// Everything time-dependent uses integer cycle counts of one 6-second
/// breath, so the loop is seamless. Layout is seeded: the same hearth
/// every launch, only the fire moves.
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

/// One flame silhouette at time [t] ∈ 0..1. The path the painter fills —
/// exposed so tests can pin the physics: `flameOutline(t: 0, ...)` and
/// `flameOutline(t: 1, ...)` must be identical (seamless loop), and the
/// whole flame must stay rooted at [baseY].
///
/// The shape: rooted wide on the coals, widest low, drawn up to a fine
/// tip. Three edge treatments make it read as fire instead of an emblem —
/// a centerline sway that grows quadratically with height (the root never
/// slides), independent left/right edge shimmer on three harmonics (edges
/// that breathe out of step read as flame surface, in step read as a
/// waving flag), and a wandering tip.
Path flameOutline({
  required double t,
  required double cx,
  required double baseY,
  required double h,
  required double w,
  double wander = 1.0,
  double phase = 0.0,
}) {
  const n = 26;

  // Width profile: rounded at the root, widest low, drawn to a fine tip.
  double width(double v) {
    final rise = v < 0.18 ? 0.72 + 0.28 * sin(v / 0.18 * pi / 2) : 1.0;
    return w * rise * pow(1 - v, 0.85) * (1 + 0.16 * sin(v * pi * 0.9));
  }

  // The spine both edges hang off — however hard it sways, the silhouette
  // stays a flame (edges are spine ± a positive width, so they can never
  // cross; free-floating edges kept collapsing into bottles at extremes).
  // Quadratic in v: the base stays planted in the coals. The last quarter
  // gets its own tip waggle.
  double spine(double v) {
    var x = cx +
        w *
            (0.50 * v * v + 0.10 * v) *
            (0.55 * sin(2 * pi * (2 * t) + phase) +
                0.45 * sin(2 * pi * (3 * t) + 1.7 + phase));
    if (v > 0.75) {
      x += wander *
          w *
          0.25 *
          ((v - 0.75) / 0.25) *
          sin(2 * pi * (5 * t) + 2.3 + phase);
    }
    return x;
  }

  // Edge shimmer — a multiplier on the local width, three harmonics,
  // phase-shifted per edge so the two sides breathe out of step (that's
  // what reads as flame surface; in step reads as a waving flag).
  double edge(double v, double p1, double p2, double p3) =>
      1 +
      wander *
          v *
          (0.24 * sin(2 * pi * (3 * t) + v * 5.1 + p1) +
              0.15 * sin(2 * pi * (5 * t) + v * 9.3 + p2) +
              0.09 * sin(2 * pi * (7 * t) + v * 13.7 + p3));

  final hEff = h *
      (1 +
          0.05 * sin(2 * pi * (4 * t) + 0.9 + phase) +
          0.03 * sin(2 * pi * (7 * t) + 2.1 + phase));

  double y(double v) => baseY - hEff * v;

  final path = Path()..moveTo(spine(0) - width(0), baseY);
  // Left edge, root to tip.
  for (var i = 1; i < n; i++) {
    final v = i / n;
    path.lineTo(spine(v) - width(v) * edge(v, 0.0, 1.3, 2.6), y(v));
  }
  path.lineTo(spine(1), y(1)); // width(1) == 0: always a clean point
  // Right edge, tip back to root.
  for (var i = n - 1; i >= 1; i--) {
    final v = i / n;
    path.lineTo(spine(v) + width(v) * edge(v, 3.1, 4.4, 5.7), y(v));
  }
  path.lineTo(spine(0) + width(0), baseY);
  // Rounded root sitting down into the coal bed.
  path.quadraticBezierTo(cx, baseY + w * 0.45, spine(0) - width(0), baseY);
  path.close();
  return path;
}

/// One coal's crust — an irregular charred lump, not a circle. Eight
/// spokes with seeded radii, smoothed through midpoints so the crust is
/// lumpy but never spiky. Exposed for tests: deterministic per [seed],
/// closed, and contained in the ellipse (rx, ry) around [center].
Path coalOutline({
  required int seed,
  required Offset center,
  required double rx,
  required double ry,
}) {
  final rnd = Random(seed);
  const n = 8;
  final pts = List<Offset>.generate(n, (i) {
    final a = 2 * pi * i / n + (rnd.nextDouble() - 0.5) * 0.35;
    final r = 0.68 + 0.32 * rnd.nextDouble();
    return Offset(
      center.dx + cos(a) * rx * r,
      center.dy + sin(a) * ry * r,
    );
  });

  Offset mid(Offset a, Offset b) => Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);

  final path = Path()..moveTo(mid(pts[n - 1], pts[0]).dx, mid(pts[n - 1], pts[0]).dy);
  for (var i = 0; i < n; i++) {
    final next = mid(pts[i], pts[(i + 1) % n]);
    path.quadraticBezierTo(pts[i].dx, pts[i].dy, next.dx, next.dy);
  }
  path.close();
  return path;
}

class _CoalSpec {
  const _CoalSpec(this.dx, this.dy, this.r, this.warmth, this.cycles,
      this.phase, this.seed, this.crackSeed);

  final double dx; // offset from center, in icon sizes
  final double dy; // below baseY, in icon sizes
  final double r; // radius, in icon sizes
  final double warmth; // 0 = dim terracotta, 1 = bright amber
  final int cycles; // glow pulses per loop — integer keeps it seamless
  final double phase;
  final int seed;
  final int crackSeed;
}

// The bed, composed by hand like the icon's: a tight overlapping mound,
// hottest under the flame, cooling outward.
const List<_CoalSpec> _coalSpecs = [
  _CoalSpec(-0.52, 0.055, 0.130, 0.20, 2, 0.10, 101, 201),
  _CoalSpec(-0.27, 0.090, 0.160, 0.55, 3, 0.45, 102, 202),
  _CoalSpec(-0.01, 0.100, 0.175, 0.95, 2, 0.80, 103, 203),
  _CoalSpec(0.25, 0.085, 0.155, 0.70, 3, 0.25, 104, 204),
  _CoalSpec(0.50, 0.050, 0.125, 0.30, 2, 0.60, 105, 205),
  _CoalSpec(-0.14, 0.025, 0.115, 0.85, 4, 0.33, 106, 206),
  _CoalSpec(0.12, 0.020, 0.110, 0.80, 3, 0.66, 107, 207),
];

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

    _paintCoals(canvas, cx, baseY);
    _paintFlame(canvas, cx, baseY);
    _paintSparks(canvas, cx, baseY);
  }

  void _paintCoals(Canvas canvas, double cx, double baseY) {
    final s = iconSize;
    final glowC = Color.lerp(EPalette.glow, hue, 0.25)!;
    final emberC = Color.lerp(EPalette.ember, hue, 0.30)!;

    for (final c in _coalSpecs) {
      final center = Offset(cx + c.dx * s, baseY + c.dy * s);
      final rx = c.r * s;
      final ry = rx * 0.62; // coals settle — wider than tall
      final crust = coalOutline(seed: c.seed, center: center, rx: rx, ry: ry);
      final pulse = 0.5 + 0.5 * sin(2 * pi * (t * c.cycles + c.phase));
      final heat = c.warmth * (0.45 + 0.55 * pulse);

      // Halo — the coal lights its neighborhood when it flares.
      canvas.drawCircle(
        center,
        rx * 1.5,
        Paint()
          ..color = Color.lerp(emberC, glowC, c.warmth)!
              .withValues(alpha: 0.40 * heat)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, rx * 0.9),
      );

      // Charred crust: near-black, faintly warmer up top where the fire is.
      canvas.drawPath(
        crust,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(center.dx, center.dy - ry),
            Offset(center.dx, center.dy + ry),
            const [Color(0xFF3B241A), Color(0xFF190E09)],
          ),
      );

      // Heat inside the crust — a glow breathing through the char, biased
      // up-and-inward toward the flame.
      canvas.save();
      canvas.clipPath(crust);
      final hot = Offset(
        center.dx - c.dx * s * 0.25,
        center.dy - ry * 0.35,
      );
      canvas.drawCircle(
        hot,
        rx * 1.15,
        Paint()
          ..shader = ui.Gradient.radial(hot, rx * 1.15, [
            glowC.withValues(alpha: (1.15 * heat).clamp(0.0, 1.0)),
            emberC.withValues(alpha: 0.62 * heat),
            emberC.withValues(alpha: 0.0),
          ], const [
            0.0,
            0.5,
            1.0,
          ]),
      );

      // Cracks — thin bright seams across the crust where the heat shows.
      final crnd = Random(c.crackSeed);
      final crack = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ry * 0.20
        ..strokeCap = StrokeCap.round
        ..color = Color.lerp(emberC, glowC, c.warmth)!
            .withValues(alpha: (0.5 + 0.5 * pulse) * c.warmth.clamp(0.35, 1.0))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, ry * 0.10);
      for (var i = 0; i < 2; i++) {
        final a = crnd.nextDouble() * 2 * pi;
        final bend = (crnd.nextDouble() - 0.5) * ry;
        final p0 = Offset(
            center.dx + cos(a) * rx * 0.9, center.dy + sin(a) * ry * 0.9);
        final p1 = Offset(center.dx + cos(a + pi) * rx * 0.7,
            center.dy + sin(a + pi) * ry * 0.7);
        canvas.drawPath(
          Path()
            ..moveTo(p0.dx, p0.dy)
            ..quadraticBezierTo(
                center.dx + bend, center.dy - bend * 0.4, p1.dx, p1.dy),
          crack,
        );
      }
      canvas.restore();
    }

    // The contact point — where flame meets bed is the hottest light here.
    final breathe = 0.5 + 0.5 * sin(2 * pi * (2 * t) + 0.4);
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx, baseY + s * 0.01),
          width: s * 0.85,
          height: s * 0.20),
      Paint()
        ..color = Color.lerp(EPalette.flameCore, hue, 0.15)!
            .withValues(alpha: 0.16 + 0.10 * breathe)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.10)
        ..blendMode = BlendMode.plus,
    );
  }

  void _paintFlame(Canvas canvas, double cx, double baseY) {
    final s = iconSize;
    final h = s * 1.22;
    final w = s * 0.38;

    // Heat layers lean toward the widget's hue so a banked fire
    // (emberDeep) dims the whole flame, not just one tongue.
    final deepTip = Color.lerp(const Color(0xFF7C3A22), hue, 0.18)!;
    final outerBase = Color.lerp(EPalette.emberDeep, hue, 0.30)!;
    final mid = Color.lerp(EPalette.ember, hue, 0.35)!;
    final bright = Color.lerp(EPalette.glow, hue, 0.25)!;
    final core = Color.lerp(EPalette.flameCore, hue, 0.15)!;

    Path outline(double scale, double lift, double wander, double phase) =>
        flameOutline(
          t: t,
          cx: cx,
          baseY: baseY - h * lift,
          h: h * scale,
          w: w * scale,
          wander: wander,
          phase: phase,
        );

    ui.Shader grad(double scale, double lift, List<Color> colors,
            List<double> stops) =>
        ui.Gradient.linear(
          Offset(cx, baseY - h * lift),
          Offset(cx, baseY - h * (lift + scale)),
          colors,
          stops,
        );

    // Soft halo — fire has no hard silhouette; its envelope glows.
    canvas.drawPath(
      outline(1.04, 0.0, 1.0, 0.0),
      Paint()
        ..color = mid.withValues(alpha: 0.22)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.16),
    );

    // Envelope: hot at the root, cooling to a deep translucent tip.
    canvas.drawPath(
      outline(1.0, 0.0, 1.0, 0.0),
      Paint()
        ..shader = grad(1.0, 0.0, [
          Color.lerp(mid, outerBase, 0.4)!,
          outerBase,
          deepTip.withValues(alpha: 0.88),
        ], const [
          0.0,
          0.45,
          1.0,
        ]),
    );

    // Body: brighter, steadier, slightly out of phase — the layer beneath
    // the surface. Edges softened so the heat layers melt into each other
    // instead of reading as nested cutouts.
    canvas.drawPath(
      outline(0.80, 0.025, 0.75, 0.5),
      Paint()
        ..shader = grad(0.80, 0.025, [
          bright,
          mid,
          mid.withValues(alpha: 0.85),
        ], const [
          0.0,
          0.55,
          1.0,
        ])
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.014),
    );

    // Inner light — additive from here in, so overlap brightens like fire.
    canvas.drawPath(
      outline(0.52, 0.045, 0.55, 1.1),
      Paint()
        ..shader = grad(0.52, 0.045, [
          core.withValues(alpha: 0.95),
          bright.withValues(alpha: 0.75),
          bright.withValues(alpha: 0.25),
        ], const [
          0.0,
          0.6,
          1.0,
        ])
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.022)
        ..blendMode = BlendMode.plus,
    );

    // The candle-bright heart.
    canvas.drawPath(
      outline(0.26, 0.065, 0.4, 1.7),
      Paint()
        ..shader = grad(0.26, 0.065, [
          Colors.white.withValues(alpha: 0.85),
          core.withValues(alpha: 0.55),
        ], const [
          0.0,
          1.0,
        ])
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.02)
        ..blendMode = BlendMode.plus,
    );

    // Twice a loop, a lick detaches from the tip, rises and burns out.
    final u = (t * 2 + 0.15) % 1.0;
    if (u < 0.34) {
      final k = u / 0.34;
      final fade = sin(pi * k);
      final tipX = cx +
          w * 0.60 * (0.55 * sin(2 * pi * (2 * t)) +
              0.45 * sin(2 * pi * (3 * t) + 1.7)) +
          w * 0.25 * sin(2 * pi * (5 * t) + 2.3);
      final lickH = h * 0.16 * (1 - 0.35 * k);
      canvas.drawPath(
        flameOutline(
          t: t,
          cx: tipX,
          baseY: baseY - h * (0.98 + 0.34 * k),
          h: lickH,
          w: w * 0.22 * (1 - 0.3 * k),
          wander: 1.4,
          phase: 3.3,
        ),
        Paint()
          ..color = bright.withValues(alpha: 0.75 * fade)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.015)
          ..blendMode = BlendMode.plus,
      );
    }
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
