#!/usr/bin/env python3
"""Emberkeep icon set — the fire-and-embers logo, generated.

Build-4 art: one elegant flame drawn with cubic beziers — a licking
S-curve to the tip, nested heat layers that each sit a little higher
(deep ember -> ember -> glow -> candle core), over a tight bed of
overlapping coals. Same palette as lib/theme.dart so the pinned icon
and the in-app hearth read as one mark.

Run from app/:  python3 tool/make_icons.py
Writes web/icons/* and web/favicon.png. Idempotent.
"""

from PIL import Image, ImageDraw, ImageFilter
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent  # app/
OUT = ROOT / "web"

# EPalette, verbatim from lib/theme.dart
BG = (0x1E, 0x14, 0x10)
BG_DEEP = (0x16, 0x0D, 0x09)
HEARTH = (0x2B, 0x18, 0x11)
EMBER = (0xE0, 0x88, 0x50)
EMBER_DEEP = (0xB9, 0x6B, 0x3F)
GLOW = (0xF2, 0xB3, 0x68)
FLAME_CORE = (0xFB, 0xE4, 0xBE)

SS = 4  # supersample factor for clean edges
MASTER = 1024


def lerp(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def cubic(p0, p1, p2, p3, n=60):
    """Sample a cubic bezier."""
    pts = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        x = (u**3 * p0[0] + 3 * u * u * t * p1[0]
             + 3 * u * t * t * p2[0] + t**3 * p3[0])
        y = (u**3 * p0[1] + 3 * u * u * t * p1[1]
             + 3 * u * t * t * p2[1] + t**3 * p3[1])
        pts.append((x, y))
    return pts


def flame_points(cx, base_y, h, lean=1.0):
    """One flame tongue, height h, base center (cx, base_y).

    Emblem geometry: rounded drop of a body, widest just below the middle,
    right edge sweeping convex to the tip, left edge with a gentle concave
    lick near the top. `lean` scales how far the tip bends right — inner
    layers lean a touch more, which is what makes the mark feel alive
    instead of lopsided (every layer shares ONE spine).
    """
    w = h * 0.36                      # half-width at the widest point
    tip = (cx + w * 0.32 * lean, base_y - h)

    pts = []
    # right edge: tip -> widest right, one convex sweep
    pts += cubic(tip,
                 (cx + w * 0.58 * lean, base_y - h * 0.74),
                 (cx + w * 1.00, base_y - h * 0.50),
                 (cx + w * 1.00, base_y - h * 0.30))
    # bottom-right rounding into the base
    pts += cubic((cx + w * 1.00, base_y - h * 0.30),
                 (cx + w * 1.00, base_y - h * 0.05),
                 (cx + w * 0.60, base_y + h * 0.02),
                 (cx, base_y + h * 0.02))
    # bottom-left rounding out of the base
    pts += cubic((cx, base_y + h * 0.02),
                 (cx - w * 0.60, base_y + h * 0.02),
                 (cx - w * 1.00, base_y - h * 0.05),
                 (cx - w * 1.00, base_y - h * 0.30))
    # left edge: widest left -> tip, with the concave lick near the top
    pts += cubic((cx - w * 1.00, base_y - h * 0.30),
                 (cx - w * 0.98, base_y - h * 0.58),
                 (cx - w * 0.10 * lean, base_y - h * 0.62),
                 tip)
    return pts


def radial_glow(size, center, radius, color, peak):
    """A soft radial glow layer (RGBA) to composite over the background."""
    layer = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(layer)
    d.ellipse(
        [center[0] - radius, center[1] - radius,
         center[0] + radius, center[1] + radius],
        fill=int(255 * peak),
    )
    layer = layer.filter(ImageFilter.GaussianBlur(radius * 0.55))
    tint = Image.new("RGBA", (size, size), color + (0,))
    tint.putalpha(layer)
    return tint


def draw_master(art_scale=1.0):
    """Full-bleed hearth. art_scale < 1 compresses the ARTWORK toward the
    center (maskable safe zone) while the night stays edge-to-edge —
    no pasted-inset seams."""
    n = MASTER * SS
    img = Image.new("RGB", (n, n), BG)

    # Hearth gradient: near-black up top, fire-warmed at the base.
    px = img.load()
    for y in range(n):
        t = y / (n - 1)
        if t < 0.45:
            row = lerp(BG_DEEP, BG, t / 0.45)
        else:
            row = lerp(BG, HEARTH, (t - 0.45) / 0.55)
        for x in range(0, n, 1):
            px[x, y] = row
    img = img.convert("RGBA")

    h = n * 0.50 * art_scale          # flame height
    cx = n / 2
    base_y = n * (0.72 - (1.0 - art_scale) * 0.16)

    # Ambient warmth pooled behind the fire.
    img.alpha_composite(radial_glow(n, (int(cx), int(base_y - h * 0.25)),
                                    int(n * 0.40), EMBER_DEEP, 0.60))

    draw = ImageDraw.Draw(img)

    # ── Coal bed: a tight, overlapping cluster tucked under the flame ───
    coals = [  # (dx of h, dy of h below base, r of h, warmth, brightness)
        (-0.26, 0.030, 0.080, 0.35, 0.55),
        (-0.13, 0.060, 0.100, 0.70, 0.90),
        (0.00, 0.070, 0.110, 0.95, 1.00),
        (0.13, 0.055, 0.095, 0.60, 0.85),
        (0.26, 0.030, 0.075, 0.30, 0.50),
    ]
    halo_layer = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo_layer)
    for dx, dy, r, warmth, bright in coals:
        c = lerp(EMBER, GLOW, warmth)
        x, y = cx + h * dx, base_y + h * dy
        rr = h * r
        hd.ellipse([x - rr * 2.0, y - rr * 2.0, x + rr * 2.0, y + rr * 2.0],
                   fill=c + (int(120 * bright),))
    halo_layer = halo_layer.filter(ImageFilter.GaussianBlur(h * 0.05))
    img.alpha_composite(halo_layer)
    for dx, dy, r, warmth, bright in coals:
        c = lerp(EMBER, GLOW, warmth)
        x, y = cx + h * dx, base_y + h * dy
        rr = h * r
        draw.ellipse([x - rr, y - rr, x + rr, y + rr],
                     fill=c + (int(255 * bright),))

    # ── Flame: soft halo, then four nested heat layers on one spine ─────
    halo = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    ImageDraw.Draw(halo).polygon(flame_points(cx, base_y, h * 1.06),
                                 fill=GLOW + (80,))
    halo = halo.filter(ImageFilter.GaussianBlur(h * 0.10))
    img.alpha_composite(halo)

    layers = [  # (height scale, base lift of h, lean, color)
        (1.00, 0.000, 1.00, EMBER_DEEP),
        (0.74, 0.020, 1.12, EMBER),
        (0.50, 0.040, 1.26, GLOW),
        (0.27, 0.058, 1.42, FLAME_CORE),
    ]
    for scale, lift, lean, color in layers:
        draw.polygon(
            flame_points(cx, base_y - h * lift, h * scale, lean=lean),
            fill=color + (255,))

    # ── Two sparks drifting off the tip — quiet, not confetti ───────────
    sparks = [  # (dx of h, dy of h above base, r of h, alpha)
        (0.30, 1.10, 0.022, 190),
        (-0.20, 0.94, 0.016, 150),
    ]
    for dx, dy, r, a in sparks:
        x, y = cx + h * dx, base_y - h * dy
        rr = h * r
        glow_dot = Image.new("RGBA", (n, n), (0, 0, 0, 0))
        ImageDraw.Draw(glow_dot).ellipse(
            [x - rr * 2, y - rr * 2, x + rr * 2, y + rr * 2],
            fill=FLAME_CORE + (a // 2,))
        img.alpha_composite(glow_dot.filter(ImageFilter.GaussianBlur(rr)))
        draw.ellipse([x - rr, y - rr, x + rr, y + rr],
                     fill=FLAME_CORE + (a,))

    return img.resize((MASTER, MASTER), Image.LANCZOS)


def save(img, name, size):
    out = OUT / name
    out.parent.mkdir(parents=True, exist_ok=True)
    img.resize((size, size), Image.LANCZOS).convert("RGB").save(out)
    print(f"  {out.relative_to(ROOT)}  {size}x{size}")


def main():
    master = draw_master()
    save(master, "icons/Icon-512.png", 512)
    save(master, "icons/Icon-192.png", 192)
    save(master, "icons/Icon-180.png", 180)
    m = draw_master(art_scale=0.74)  # 0.70 safe zone + a hair of margin
    save(m, "icons/Icon-maskable-512.png", 512)
    save(m, "icons/Icon-maskable-192.png", 192)
    save(master, "favicon.png", 64)


if __name__ == "__main__":
    main()
