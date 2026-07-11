#!/usr/bin/env python3
"""Emberkeep icon set — the fire-and-embers logo, generated.

Build-5 art — the realism pass (Allysa: real flames, not stylized
tongues; embers that read as real glowing coals). The build-4 spine and
silhouette stay, but the fill is now light instead of ink: the flame is
one silhouette filled with a vertical heat gradient (candle-bright at
the root, cooling through amber and terracotta to a deep red tip) plus a
radial hot-core low in the body and a soft luminous edge; the coals are
irregular charred lumps — near-black crust, an inner glow breathing
through, bright cracks across the top — instead of glowing dots. Same
palette as lib/theme.dart so the pinned icon and the in-app hearth read
as one fire.

Run from app/:  python3 tool/make_icons.py
Writes web/icons/* and web/favicon.png. Idempotent.
"""

from PIL import Image, ImageChops, ImageDraw, ImageFilter
import math
import pathlib
import random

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


def coal_points(seed, cx, cy, rx, ry, n=9):
    """An irregular charred lump — seeded spokes, so it's the same coal
    every regeneration. Mirrors lib/ui/ember_fire.dart's coalOutline."""
    rnd = random.Random(seed)
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n + (rnd.random() - 0.5) * 0.35
        r = 0.68 + 0.32 * rnd.random()
        pts.append((cx + math.cos(a) * rx * r, cy + math.sin(a) * ry * r))
    # Smooth through midpoints with quadratics, like the app does.
    out = []
    m = len(pts)
    for i in range(m):
        p = pts[i]
        q = pts[(i + 1) % m]
        mid0 = ((pts[i - 1][0] + p[0]) / 2, (pts[i - 1][1] + p[1]) / 2)
        mid1 = ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2)
        for j in range(13):
            t = j / 12
            u = 1 - t
            out.append((u * u * mid0[0] + 2 * u * t * p[0] + t * t * mid1[0],
                        u * u * mid0[1] + 2 * u * t * p[1] + t * t * mid1[1]))
    return out


def vertical_gradient(size, y_top, y_bottom, stops):
    """An RGB gradient image: stops are (t, color) with t=0 at y_top and
    t=1 at y_bottom; clamped beyond. Built as a 1px strip then stretched —
    per-pixel loops at 4096² are what made the bg fill slow."""
    strip = Image.new("RGB", (1, size), stops[0][1])
    px = strip.load()
    for y in range(size):
        t = (y - y_top) / max(1.0, (y_bottom - y_top))
        t = max(0.0, min(1.0, t))
        row = stops[-1][1]
        for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
            if t <= t1:
                f = 0 if t1 == t0 else (t - t0) / (t1 - t0)
                row = lerp(c0, c1, f)
                break
        px[0, y] = row
    return strip.resize((size, size))


def masked(gradient_img, mask):
    """Cut a silhouette out of a gradient: RGBA image, alpha = mask."""
    out = gradient_img.convert("RGBA")
    out.putalpha(mask)
    return out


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

    # ── Coal bed: irregular charred lumps, glowing from within ──────────
    CRUST_TOP = (0x3B, 0x24, 0x1A)
    CRUST_BOTTOM = (0x19, 0x0E, 0x09)
    coals = [  # (dx of h, dy of h below base, r of h, warmth, bright, seed)
        (-0.28, 0.020, 0.085, 0.30, 0.55, 11),
        (-0.14, 0.050, 0.105, 0.65, 0.90, 12),
        (0.01, 0.060, 0.115, 0.95, 1.00, 13),
        (0.15, 0.045, 0.100, 0.60, 0.85, 14),
        (0.28, 0.018, 0.080, 0.28, 0.50, 15),
        (-0.06, 0.005, 0.075, 0.85, 0.95, 16),
        (0.07, 0.000, 0.070, 0.80, 0.90, 17),
    ]
    # The bed lights its surroundings where the hot coals flare.
    halo_layer = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo_layer)
    for dx, dy, r, warmth, bright, seed in coals:
        c = lerp(EMBER, GLOW, warmth)
        x, y = cx + h * dx, base_y + h * dy
        rr = h * r
        hd.ellipse([x - rr * 1.9, y - rr * 1.9, x + rr * 1.9, y + rr * 1.9],
                   fill=c + (int(95 * bright * warmth),))
    halo_layer = halo_layer.filter(ImageFilter.GaussianBlur(h * 0.05))
    img.alpha_composite(halo_layer)

    for dx, dy, r, warmth, bright, seed in coals:
        x, y = cx + h * dx, base_y + h * dy
        rx, ry = h * r, h * r * 0.62
        crust = coal_points(seed, x, y, rx, ry)

        body = Image.new("L", (n, n), 0)
        ImageDraw.Draw(body).polygon(crust, fill=255)

        # Charred crust — near-black, a shade warmer where it faces the fire.
        crust_grad = vertical_gradient(
            n, y - ry, y + ry, [(0.0, CRUST_TOP), (1.0, CRUST_BOTTOM)])
        img.alpha_composite(masked(crust_grad, body))

        # Heat breathing through the crust, biased up toward the flame.
        glow_l = Image.new("L", (n, n), 0)
        hot = (x - h * dx * 0.25, y - ry * 0.35)
        ImageDraw.Draw(glow_l).ellipse(
            [hot[0] - rx * 1.15, hot[1] - rx * 1.15,
             hot[0] + rx * 1.15, hot[1] + rx * 1.15],
            fill=int(255 * bright * max(0.4, warmth)))
        glow_l = glow_l.filter(ImageFilter.GaussianBlur(rx * 0.40))
        glow_l = ImageChops.multiply(glow_l, body)
        tint = Image.new("RGBA", (n, n), lerp(EMBER, GLOW, warmth) + (0,))
        tint.putalpha(glow_l)
        img.alpha_composite(tint)

        # Cracks — bright seams across the crust where the heat shows.
        crnd = random.Random(seed * 7 + 1)
        crack_l = Image.new("L", (n, n), 0)
        cd = ImageDraw.Draw(crack_l)
        for _ in range(2):
            a = crnd.random() * 2 * math.pi
            bend = (crnd.random() - 0.5) * ry
            p0 = (x + math.cos(a) * rx * 0.9, y + math.sin(a) * ry * 0.9)
            p1 = (x + math.cos(a + math.pi) * rx * 0.7,
                  y + math.sin(a + math.pi) * ry * 0.7)
            ctrl = (x + bend, y - bend * 0.4)
            pts = []
            for j in range(25):
                t = j / 24
                u = 1 - t
                pts.append((u * u * p0[0] + 2 * u * t * ctrl[0] + t * t * p1[0],
                            u * u * p0[1] + 2 * u * t * ctrl[1] + t * t * p1[1]))
            cd.line(pts, fill=int(235 * max(0.35, warmth)),
                    width=max(2, int(ry * 0.18)), joint="curve")
        crack_l = crack_l.filter(ImageFilter.GaussianBlur(ry * 0.08))
        crack_l = ImageChops.multiply(crack_l, body)
        tint = Image.new("RGBA", (n, n), lerp(EMBER, GLOW, warmth) + (0,))
        tint.putalpha(crack_l)
        img.alpha_composite(tint)

    # The contact point — flame meeting bed is the hottest light here.
    contact = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    ImageDraw.Draw(contact).ellipse(
        [cx - h * 0.30, base_y - h * 0.045, cx + h * 0.30, base_y + h * 0.055],
        fill=FLAME_CORE + (110,))
    img.alpha_composite(contact.filter(ImageFilter.GaussianBlur(h * 0.045)))

    # ── Flame: one silhouette filled with LIGHT, not nested inks ────────
    DEEP_TIP = (0x7C, 0x3A, 0x22)
    sil = Image.new("L", (n, n), 0)
    ImageDraw.Draw(sil).polygon(flame_points(cx, base_y, h), fill=255)

    # Soft halo — fire has no hard silhouette; its envelope glows.
    halo = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    ImageDraw.Draw(halo).polygon(flame_points(cx, base_y, h * 1.04),
                                 fill=EMBER + (60,))
    img.alpha_composite(halo.filter(ImageFilter.GaussianBlur(h * 0.06)))

    # Heat gradient up the body: candle-bright root -> amber -> terracotta
    # -> deep red tip (top of the flame is the coolest part you can see).
    grad = vertical_gradient(n, base_y - h, base_y + h * 0.02, [
        (0.00, DEEP_TIP),
        (0.30, EMBER_DEEP),
        (0.55, EMBER),
        (0.80, GLOW),
        (1.00, FLAME_CORE),
    ])
    # A whisper of blur on the silhouette so the edge is luminous, not cut.
    img.alpha_composite(masked(grad, sil.filter(
        ImageFilter.GaussianBlur(h * 0.004))))

    # Hot core low in the body — the light everything else is lit by.
    core_l = Image.new("L", (n, n), 0)
    ImageDraw.Draw(core_l).ellipse(
        [cx - h * 0.20, base_y - h * 0.40, cx + h * 0.20, base_y + h * 0.01],
        fill=235)
    core_l = core_l.filter(ImageFilter.GaussianBlur(h * 0.10))
    core_l = ImageChops.multiply(core_l, sil)
    core = Image.new("RGBA", (n, n), FLAME_CORE + (0,))
    core.putalpha(core_l)
    img.alpha_composite(core)

    # Inner tongues of brighter flame — the layered heart that makes it
    # read as fire, each filled with its own gradient, leaning with the
    # spine, edges just barely softened.
    for scale, lift, lean, top_c, base_c, alpha, blur in [
        (0.66, 0.025, 1.18, EMBER, GLOW, 225, 0.010),
        (0.40, 0.050, 1.35, GLOW, FLAME_CORE, 240, 0.006),
    ]:
        tongue_l = Image.new("L", (n, n), 0)
        ImageDraw.Draw(tongue_l).polygon(
            flame_points(cx, base_y - h * lift, h * scale, lean=lean),
            fill=alpha)
        tongue_l = tongue_l.filter(ImageFilter.GaussianBlur(h * blur))
        tongue_grad = vertical_gradient(
            n, base_y - h * (lift + scale), base_y + h * 0.02,
            [(0.0, top_c), (1.0, base_c)])
        tongue = tongue_grad.convert("RGBA")
        tongue.putalpha(tongue_l)
        img.alpha_composite(tongue)

    # A small lick just detached from the tip, burning out as it rises.
    lick = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    ImageDraw.Draw(lick).polygon(
        flame_points(cx + h * 0.10, base_y - h * 1.065, h * 0.10, lean=1.5),
        fill=GLOW + (150,))
    img.alpha_composite(lick.filter(ImageFilter.GaussianBlur(h * 0.005)))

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
