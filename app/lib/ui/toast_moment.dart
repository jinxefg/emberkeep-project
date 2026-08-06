import 'dart:math';

import 'package:flutter/material.dart';

import '../theme.dart';

/// The toast moment (Allysa, 2026-08): after a win lands, an ember toasts a
/// marshmallow for a beat — a wordless, subtle "nice one". Never a badge,
/// never a score, never a sound. It plays once over the hearth and gets out
/// of the way. (The s'more lives HERE, not on the app icon — Allysa,
/// 2026-07-10.)
///
/// Fired as a self-removing overlay entry so any caller can trigger it after
/// the capture sheet has already closed.
void showToastMoment(OverlayState overlay) {
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _ToastMoment(onDone: entry.remove),
  );
  overlay.insert(entry);
}

class _ToastMoment extends StatefulWidget {
  const _ToastMoment({required this.onDone});

  final VoidCallback onDone;

  @override
  State<_ToastMoment> createState() => _ToastMomentState();
}

class _ToastMomentState extends State<_ToastMoment>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _reduced = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    )..addStatusListener((s) {
        if (s == AnimationStatus.completed) widget.onDone();
      });
    // Kick off after the first frame so we can read MediaQuery for
    // reduced-motion and skip the animation if the user asked for calm.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (_reduced) {
        _c.duration = const Duration(milliseconds: 850);
      }
      _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: Align(
          alignment: const Alignment(0, 0.62),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
              size: const Size(84, 96),
              painter: _MarshmallowPainter(t: _c.value, reduced: _reduced),
            ),
          ),
        ),
      ),
    );
  }
}

/// A marshmallow on a stick over a low flame: it warms from cream to a
/// toasted gold, throws a soft glow, sheds one tiny rising wisp, then the
/// whole thing fades. In reduced-motion it simply appears warm and fades —
/// no travel, no flicker.
class _MarshmallowPainter extends CustomPainter {
  _MarshmallowPainter({required this.t, required this.reduced});

  final double t; // 0..1
  final bool reduced;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // Overall envelope: rise in, hold, fade out.
    final appear = Curves.easeOut.transform((t / 0.22).clamp(0.0, 1.0));
    final fade = 1.0 - Curves.easeIn.transform(((t - 0.72) / 0.28).clamp(0.0, 1.0));
    final alpha = (reduced ? 1.0 : appear) * fade;
    if (alpha <= 0) return;

    // The marshmallow sits near the top of the box; a thin stick angles down.
    final cx = w * 0.5;
    final my = h * 0.34;
    final r = w * 0.19;

    // Stick.
    final stick = Paint()
      ..color = const Color(0xFF7A5A3A).withValues(alpha: 0.85 * alpha)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx + r * 0.2, my + r * 0.4),
      Offset(w * 0.86, h * 0.98),
      stick,
    );

    // How toasted: cream at the start, warm gold by the end.
    final toast = reduced ? 0.6 : Curves.easeIn.transform(t.clamp(0.0, 1.0));
    final skin = Color.lerp(EPalette.flameCore, const Color(0xFFC17A2E), toast)!;

    // Soft heat glow behind the marshmallow.
    final glow = Paint()
      ..color = EPalette.glow.withValues(alpha: 0.28 * alpha)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawCircle(Offset(cx, my), r * 1.7, glow);

    // The marshmallow — a soft rounded capsule.
    final body = Paint()..color = skin.withValues(alpha: alpha);
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, my), width: r * 2, height: r * 2.3),
      Radius.circular(r * 0.7),
    );
    canvas.drawRRect(rect, body);

    // A darker toasted underside.
    final under = Paint()
      ..color = Color.lerp(skin, const Color(0xFF5A3410), 0.5)!
          .withValues(alpha: 0.5 * alpha * toast);
    canvas.save();
    canvas.clipRRect(rect);
    canvas.drawCircle(Offset(cx, my + r * 0.9), r * 1.1, under);
    canvas.restore();

    // A tiny highlight so it reads plump, not flat.
    final shine = Paint()..color = Colors.white.withValues(alpha: 0.35 * alpha);
    canvas.drawCircle(Offset(cx - r * 0.35, my - r * 0.5), r * 0.28, shine);

    // One small wisp of heat rising off the top (skipped in reduced-motion).
    if (!reduced && t > 0.25) {
      final wispT = ((t - 0.25) / 0.6).clamp(0.0, 1.0);
      final wisp = Paint()
        ..color = EPalette.creamSoft
            .withValues(alpha: 0.22 * (1 - wispT) * alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      final path = Path()..moveTo(cx, my - r * 1.1);
      final rise = wispT * r * 1.8;
      path.quadraticBezierTo(
        cx + sin(wispT * pi * 2) * 4, my - r * 1.1 - rise * 0.5,
        cx + sin(wispT * pi * 3) * 5, my - r * 1.1 - rise,
      );
      canvas.drawPath(path, wisp);
    }
  }

  @override
  bool shouldRepaint(_MarshmallowPainter old) =>
      old.t != t || old.reduced != reduced;
}
