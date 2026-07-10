#!/usr/bin/env python3
"""Emberkeep icon set — the fire-and-embers logo, generated.

The icon is the same fire the app draws live in ui/ember_fire.dart: three
nested flame tongues over a bed of glowing coals, on the espresso night of
the hearth gradient. Same silhouette math, same palette, so the pinned
home-screen icon and the in-app hearth read as one mark.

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


def quad(p0, p1, p2, n=48):
    """Sample a quadratic bezier."""
    pts = []
    for i in range(n + 1):
        t = i / n
        x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t**2 * p2[0]
        y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t**2 * p2[1]
        pts.append((x, y))
    return pts


def flame_points(cx, base_y, s, scale, sway):
    """One flame tongue — the exact silhouette ui/ember_fire.dart paints."""
    h = s * 1.10 * scale
    w = s * 0.46 * scale
    sx = sway * s

    pts = []
    pts += quad((cx - w, base_y),
                (cx - w * 0.95, base_y - h * 0.52),
                (cx + sx * 0.5 - w * 0.20, base_y - h * 0.72))
    pts += quad((cx + sx * 0.5 - w * 0.20, base_y - h * 0.72),
                (cx + sx - w * 0.04, base_y - h * 0.88),
                (cx + sx, base_y - h))
    pts += quad((cx + sx, base_y - h),
                (cx + sx + w * 0.30, base_y - h * 0.70),
                (cx + w * 0.62, base_y - h * 0.42))
    pts += quad((cx + w * 0.62, base_y - h * 0.42),
                (cx + w * 1.04, base_y - h * 0.16),
                (cx + w, base_y))
    pts += quad((cx + w, base_y),
                (cx, base_y + w * 0.55),
                (cx - w, base_y))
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

    s = n * 0.44 * art_scale  # nominal flame size
    cx = n / 2
    # flame roots low, sky above the tip; maskable pulls toward center
    base_y = n * (0.74 - (1.0 - art_scale) * 0.16)

    # Ambient warmth pooled around the bed.
    img.alpha_composite(radial_glow(n, (int(cx), int(base_y + s * 0.05)),
                                    int(n * 0.42), EMBER_DEEP, 0.55))

    draw = ImageDraw.Draw(img)

    # ── Coal bed: seven embers, halo then core ──────────────────────────
    coals = [  # (dx of width, dy below base, r of s, warmth, brightness)
        (0.22, 0.050, 0.085, 0.2, 0.70),
        (0.32, 0.090, 0.075, 0.7, 0.95),
        (0.41, 0.040, 0.100, 0.4, 0.85),
        (0.50, 0.100, 0.080, 0.9, 1.00),
        (0.59, 0.045, 0.095, 0.3, 0.80),
        (0.69, 0.085, 0.070, 0.6, 0.90),
        (0.78, 0.050, 0.060, 0.5, 0.70),
        (0.36, 0.130, 0.055, 0.8, 0.85),
        (0.63, 0.125, 0.060, 0.5, 0.80),
    ]
    halo_layer = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo_layer)
    for dx, dy, r, warmth, bright in coals:
        c = lerp(EMBER, GLOW, warmth)
        x = cx + (dx - 0.5) * n * art_scale
        y = base_y + n * dy * art_scale
        rr = s * r
        hd.ellipse([x - rr * 2.2, y - rr * 2.2, x + rr * 2.2, y + rr * 2.2],
                   fill=c + (int(110 * bright),))
    halo_layer = halo_layer.filter(ImageFilter.GaussianBlur(s * 0.05))
    img.alpha_composite(halo_layer)
    for dx, dy, r, warmth, bright in coals:
        c = lerp(EMBER, GLOW, warmth)
        x = cx + (dx - 0.5) * n * art_scale
        y = base_y + n * dy * art_scale
        rr = s * r
        draw.ellipse([x - rr, y - rr, x + rr, y + rr],
                     fill=c + (int(255 * bright),))

    # ── Flame: blurred halo, then the four tongues ──────────────────────
    sway = 0.10  # a still frame of the live flame's sway — gives it life
    halo = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    ImageDraw.Draw(halo).polygon(flame_points(cx, base_y, s, 1.08, sway),
                                 fill=GLOW + (90,))
    halo = halo.filter(ImageFilter.GaussianBlur(s * 0.09))
    img.alpha_composite(halo)

    for scale, shift, color in [
        (1.00, 1.0, EMBER_DEEP),
        (0.72, 1.5, EMBER),
        (0.46, 2.0, GLOW),
        (0.24, 2.4, FLAME_CORE),
    ]:
        draw.polygon(flame_points(cx, base_y, s, scale, sway * shift * 0.45),
                     fill=color + (255,))

    # ── Sparks drifting off the flame's edge ────────────────────────────
    sparks = [  # (dx of s, dy of s above base, r of s, alpha)
        (0.34, 1.18, 0.030, 200),
        (-0.28, 0.98, 0.024, 170),
        (0.16, 1.38, 0.018, 140),
    ]
    for dx, dy, r, a in sparks:
        x, y = cx + s * dx, base_y - s * dy
        rr = s * r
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
