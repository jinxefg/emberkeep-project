import 'dart:math';

import 'package:flutter/material.dart';

import '../models/models.dart';

/// The scrapbook's craft box (Allysa's spec, 2026-07-11: scrapbook, NOT
/// corkboard — pretty themed scrapbook-paper backgrounds + built-in themed
/// stickers you place around your photos and scraps).
///
/// Papers are painted, not bitmaps: each style is a warm base with its own
/// pattern — kraft flecks, gingham, dots, ruled lines, sprigs, a starry
/// night sheet. Scraps read as real paper pieces (light, inked in espresso)
/// resting in the firelit room; the one dark paper flips its ink to cream.

class PaperStyle {
  const PaperStyle({
    required this.name,
    required this.base,
    required this.baseLow,
    required this.ink,
    required this.inkSoft,
  });

  final String name;
  final Color base;

  /// Bottom of the sheet's light gradient — a touch shaded, so the paper
  /// has a face and not a flat fill.
  final Color baseLow;
  final Color ink;
  final Color inkSoft;
}

/// Index into this list is what a scrap stores as `paper`.
const paperStyles = <PaperStyle>[
  PaperStyle(
    name: 'Kraft',
    base: Color(0xFFC7A87F),
    baseLow: Color(0xFFB8976D),
    ink: Color(0xFF33231A),
    inkSoft: Color(0xFF6A5140),
  ),
  PaperStyle(
    name: 'Cream',
    base: Color(0xFFF0E4CC),
    baseLow: Color(0xFFE4D4B6),
    ink: Color(0xFF33231A),
    inkSoft: Color(0xFF77603F),
  ),
  PaperStyle(
    name: 'Gingham',
    base: Color(0xFFEFDFC5),
    baseLow: Color(0xFFE6D2B2),
    ink: Color(0xFF3A2317),
    inkSoft: Color(0xFF7A5A42),
  ),
  PaperStyle(
    name: 'Dotty',
    base: Color(0xFFE8D2BC),
    baseLow: Color(0xFFDDC2A6),
    ink: Color(0xFF33231A),
    inkSoft: Color(0xFF6F5340),
  ),
  PaperStyle(
    name: 'Ruled',
    base: Color(0xFFF2E8D2),
    baseLow: Color(0xFFE8DABC),
    ink: Color(0xFF31251C),
    inkSoft: Color(0xFF6E5C42),
  ),
  PaperStyle(
    name: 'Sprigs',
    base: Color(0xFFE7E2C6),
    baseLow: Color(0xFFDAD2B0),
    ink: Color(0xFF2F2A1B),
    inkSoft: Color(0xFF67603F),
  ),
  PaperStyle(
    name: 'Night',
    base: Color(0xFF41302A),
    baseLow: Color(0xFF352620),
    ink: Color(0xFFF2E6D2),
    inkSoft: Color(0xFFC5AE93),
  ),
];

PaperStyle paperStyle(int index) =>
    paperStyles[index.clamp(0, paperStyles.length - 1)];

/// Paints one sheet: base gradient, then the style's pattern, then a few
/// seeded flecks so no two sheets read stamped from one die.
class ScrapPaperPainter extends CustomPainter {
  const ScrapPaperPainter({required this.style, required this.seed});

  final int style;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final spec = paperStyle(style);
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [spec.base, spec.baseLow],
        ).createShader(rect),
    );

    final rnd = Random(seed);
    switch (style) {
      case 2:
        _gingham(canvas, size);
      case 3:
        _dots(canvas, size);
      case 4:
        _ruled(canvas, size);
      case 5:
        _sprigs(canvas, size, rnd);
      case 6:
        _stars(canvas, size, rnd);
      default:
        break; // kraft + cream live on grain alone
    }

    _grain(canvas, size, rnd, dark: style != 6);
  }

  /// Two-way translucent stripes — where they cross, the check deepens,
  /// which is exactly how woven gingham works.
  void _gingham(Canvas canvas, Size size) {
    final stripe = Paint()..color = const Color(0x33C96F4A);
    const step = 26.0;
    const w = 12.0;
    for (var x = step / 2; x < size.width; x += step) {
      canvas.drawRect(Rect.fromLTWH(x - w / 2, 0, w, size.height), stripe);
    }
    for (var y = step / 2; y < size.height; y += step) {
      canvas.drawRect(Rect.fromLTWH(0, y - w / 2, size.width, w), stripe);
    }
  }

  void _dots(Canvas canvas, Size size) {
    final dot = Paint()..color = const Color(0x59F6EBD9);
    const step = 24.0;
    var row = 0;
    for (var y = 10.0; y < size.height; y += step) {
      final shift = row.isOdd ? step / 2 : 0.0;
      for (var x = 10.0 + shift; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 3.2, dot);
      }
      row++;
    }
  }

  void _ruled(Canvas canvas, Size size) {
    final line = Paint()
      ..color = const Color(0x40889271)
      ..strokeWidth = 1.1;
    for (var y = 26.0; y < size.height; y += 24) {
      canvas.drawLine(Offset(8, y), Offset(size.width - 8, y), line);
    }
    canvas.drawLine(
      const Offset(30, 0),
      Offset(30, size.height),
      Paint()
        ..color = const Color(0x4DC9705A)
        ..strokeWidth = 1.3,
    );
  }

  /// Little hand-drawn stems: a curved stroke with leaf pairs. Sparse —
  /// pressed flowers, not wallpaper.
  void _sprigs(Canvas canvas, Size size, Random rnd) {
    final n = max(3, (size.width * size.height / 16000).round());
    for (var i = 0; i < n; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final a = rnd.nextDouble() * pi * 2;
      final len = 16 + rnd.nextDouble() * 10;
      final stem = Paint()
        ..color = const Color(0x738A9471)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      final tip = Offset(x + cos(a) * len, y + sin(a) * len);
      final ctrl = Offset(
        x + cos(a + 0.5) * len * 0.6,
        y + sin(a + 0.5) * len * 0.6,
      );
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..quadraticBezierTo(ctrl.dx, ctrl.dy, tip.dx, tip.dy),
        stem,
      );
      final leaf = Paint()..color = const Color(0x668A9471);
      for (final t in const [0.4, 0.7]) {
        final p = Offset(x + (tip.dx - x) * t, y + (tip.dy - y) * t);
        canvas.drawOval(
          Rect.fromCenter(center: p, width: 7, height: 3.4),
          leaf,
        );
      }
      canvas.drawCircle(tip, 2.4, Paint()..color = const Color(0x80C9705A));
    }
  }

  /// Tiny gold four-point needles on the dark sheet — the night paper.
  void _stars(Canvas canvas, Size size, Random rnd) {
    final n = max(6, (size.width * size.height / 9000).round());
    for (var i = 0; i < n; i++) {
      final c = Offset(
        rnd.nextDouble() * size.width,
        rnd.nextDouble() * size.height,
      );
      final r = 1.6 + rnd.nextDouble() * 2.6;
      final gold = Paint()
        ..color = Color(0xFFF2B368)
            .withValues(alpha: 0.35 + rnd.nextDouble() * 0.4);
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - r)
          ..quadraticBezierTo(c.dx + r * 0.18, c.dy - r * 0.18, c.dx + r, c.dy)
          ..quadraticBezierTo(c.dx + r * 0.18, c.dy + r * 0.18, c.dx, c.dy + r)
          ..quadraticBezierTo(c.dx - r * 0.18, c.dy + r * 0.18, c.dx - r, c.dy)
          ..quadraticBezierTo(c.dx - r * 0.18, c.dy - r * 0.18, c.dx, c.dy - r)
          ..close(),
        gold,
      );
    }
  }

  void _grain(Canvas canvas, Size size, Random rnd, {required bool dark}) {
    final fleck = Paint();
    final n = max(8, (size.width * size.height / 6000).round());
    for (var i = 0; i < n; i++) {
      fleck.color = (dark ? Colors.black : Colors.white)
          .withValues(alpha: 0.03 + rnd.nextDouble() * 0.05);
      canvas.drawCircle(
        Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height),
        0.5 + rnd.nextDouble() * 1.1,
        fleck,
      );
    }
  }

  @override
  bool shouldRepaint(ScrapPaperPainter old) =>
      old.style != style || old.seed != seed;
}

/// The rooms' backdrops: the same paper language, dimmed into the firelit
/// night so the room reads as an open scrapbook without leaving the keep.
class RoomBackdrop extends StatelessWidget {
  const RoomBackdrop({super.key, required this.board, required this.child});

  final ScrapBoard board;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: _BackdropPainter(board: board)),
        child,
      ],
    );
  }
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter({required this.board});

  final ScrapBoard board;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = Random(board.index + 11);
    if (board == ScrapBoard.journal) {
      // A dim kraft spread: broad weave lines + flecks, clearly paper.
      final weave = Paint()
        ..color = const Color(0x14F4EADD)
        ..strokeWidth = 1.0;
      for (var y = 0.0; y < size.height; y += 7) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), weave);
      }
      final fleck = Paint();
      for (var i = 0; i < 130; i++) {
        fleck.color = (rnd.nextBool() ? Colors.black : const Color(0xFFF4EADD))
            .withValues(alpha: 0.05 + rnd.nextDouble() * 0.07);
        canvas.drawCircle(
          Offset(
              rnd.nextDouble() * size.width, rnd.nextDouble() * size.height),
          0.7 + rnd.nextDouble() * 1.6,
          fleck,
        );
      }
    } else {
      // The vision room looks out: a warm night sheet strewn with gold.
      final glow = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFF2B368).withValues(alpha: 0.10),
            const Color(0x00F2B368),
          ],
        ).createShader(
          Rect.fromCircle(
            center: Offset(size.width * 0.5, size.height * 0.12),
            radius: size.width * 0.8,
          ),
        );
      canvas.drawRect(Offset.zero & size, glow);
      for (var i = 0; i < 70; i++) {
        final c = Offset(
            rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
        canvas.drawCircle(
          c,
          0.6 + rnd.nextDouble() * 1.2,
          Paint()
            ..color = const Color(0xFFF2B368)
                .withValues(alpha: 0.08 + rnd.nextDouble() * 0.22),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.board != board;
}

// ── Stickers ──────────────────────────────────────────────────────────────

/// Each room's built-in sticker set — themed, per the spec. Codes are
/// stored on the scrap; emoji render as themselves, `tape:<n>` as a painted
/// washi strip.
const journalStickers = <String>[
  'emoji:🍂', 'emoji:🌼', 'emoji:☕', 'emoji:🕯️', 'emoji:🧸', 'emoji:✉️',
  'emoji:🎀', 'emoji:🍄', 'emoji:🫖', 'emoji:🌿', 'emoji:📎', 'emoji:⭐',
  'tape:0', 'tape:1', 'tape:2', 'tape:3',
];

const visionStickers = <String>[
  'emoji:✨', 'emoji:🌅', 'emoji:🧭', 'emoji:🗝️', 'emoji:🕊️', 'emoji:🌱',
  'emoji:💫', 'emoji:🏔️', 'emoji:📖', 'emoji:✈️', 'emoji:🌊', 'emoji:🔥',
  'tape:0', 'tape:1', 'tape:2', 'tape:3',
];

List<String> stickerSetFor(ScrapBoard board) =>
    board == ScrapBoard.journal ? journalStickers : visionStickers;

const _tapeColors = <Color>[
  Color(0xB3D08B6E), // terracotta
  Color(0xB39DB18F), // sage
  Color(0xB3E9C489), // gold
  Color(0xB3C98F7E), // clay
];

/// Base edge (before the size step) a sticker occupies — used both to draw
/// and to convert a drag into the stored 0..1 position.
double stickerEdge(int sizeStep) => switch (sizeStep) {
      0 => 26.0,
      1 => 36.0,
      _ => 50.0,
    };

/// One sticker, rendered. Tilt is seeded from the code and slot so it holds
/// still across rebuilds but no two stickers rest identically.
class StickerFace extends StatelessWidget {
  const StickerFace({
    super.key,
    required this.code,
    required this.sizeStep,
    required this.slot,
  });

  final String code;
  final int sizeStep;
  final int slot;

  @override
  Widget build(BuildContext context) {
    final edge = stickerEdge(sizeStep);
    final tilt = (((code.hashCode + slot * 37) % 9) - 4) * 0.045;
    Widget face;
    if (code.startsWith('tape:')) {
      final variant = int.tryParse(code.substring(5)) ?? 0;
      face = CustomPaint(
        size: Size(edge * 1.7, edge * 0.55),
        painter: _WashiPainter(
            color: _tapeColors[variant % _tapeColors.length]),
      );
    } else {
      face = Text(
        code.startsWith('emoji:') ? code.substring(6) : code,
        style: TextStyle(fontSize: edge * 0.78, height: 1),
      );
    }
    return Transform.rotate(angle: tilt, child: face);
  }
}

/// A strip of washi tape: translucent, torn zigzag ends, faint lighter
/// bands along its length, a whisper of shadow under it.
class _WashiPainter extends CustomPainter {
  const _WashiPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const tooth = 3.2;
    final path = Path()..moveTo(tooth, 0);
    path.lineTo(w - tooth, 0);
    var y = 0.0;
    var out = true;
    while (y < h) {
      y = min(y + h / 4, h);
      path.lineTo(out ? w : w - tooth, y);
      out = !out;
    }
    path.lineTo(tooth, h);
    y = h;
    out = false;
    while (y > 0) {
      y = max(y - h / 4, 0);
      path.lineTo(out ? 0 : tooth, y);
      out = !out;
    }
    path.close();

    canvas.drawPath(
      path.shift(const Offset(0, 1.2)),
      Paint()..color = Colors.black.withValues(alpha: 0.12),
    );
    canvas.drawPath(path, Paint()..color = color);
    final band = Paint()..color = Colors.white.withValues(alpha: 0.16);
    for (final t in const [0.28, 0.62]) {
      canvas.drawRect(Rect.fromLTWH(w * t, 0, w * 0.07, h), band);
    }
  }

  @override
  bool shouldRepaint(_WashiPainter old) => old.color != color;
}
