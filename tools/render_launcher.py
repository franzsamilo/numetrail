"""Render the Numetrail launcher icon from primitives.

We can't ship a CairoSVG/Inkscape dependency on this machine (the Avast TLS
intercept blocks pip from pulling cairosvg), so this script encodes the
SVG geometry as PIL draw calls and renders two PNGs:

  assets/icon/launcher.png            (full icon with sky-canvas backdrop)
  assets/icon/launcher_foreground.png (icon only, transparent background —
                                       used by Android adaptive icons +
                                       flutter_native_splash)

Run after editing assets/icon/numetrail_logo.svg if you want the launcher
to pick up the changes — flutter_launcher_icons then takes these PNGs and
generates the per-density variants under android/.

Usage:
    python tools/render_launcher.py
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw

# ---------------------------------------------------------------------------
# Palette (matches lib/design/colors.dart "Sky")
# ---------------------------------------------------------------------------

CANVAS = (0xEE, 0xF4, 0xFA, 255)       # #EEF4FA
CORAL = (0x3B, 0x82, 0xF6, 255)        # #3B82F6 (sky blue)
CORAL_DEEP = (0x1E, 0x40, 0xAF, 255)   # #1E40AF
SAFFRON = (0xFC, 0xD3, 0x4D, 255)      # #FCD34D
SLATE = (0x0F, 0x17, 0x2A, 255)        # #0F172A
PAPER = (0xFF, 0xFF, 0xFF, 255)        # #FFFFFF

OUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "icon"
SIZE = 1024


def lerp_color(a: tuple, b: tuple, t: float) -> tuple:
    """Linear-interpolate two RGBA tuples by `t` in [0, 1]."""
    return tuple(int(a[i] * (1 - t) + b[i] * t) for i in range(4))


def with_alpha(rgba: tuple, alpha: int) -> tuple:
    return (rgba[0], rgba[1], rgba[2], alpha)


def draw_diamond(draw: ImageDraw.ImageDraw, top, right, bottom, left, fill):
    draw.polygon([top, right, bottom, left], fill=fill)


def draw_rotated_ellipse(img: Image.Image, cx, cy, rx, ry, angle_deg, fill_rgba):
    """Draw an axis-aligned ellipse on a transparent layer, rotate it,
    and paste back onto `img`. PIL's ImageDraw can't rotate ellipses in
    place, so this is the workaround."""
    bbox_size = int(max(rx, ry) * 4)
    layer = Image.new("RGBA", (bbox_size, bbox_size), (0, 0, 0, 0))
    lx = bbox_size / 2
    ly = bbox_size / 2
    ld = ImageDraw.Draw(layer)
    ld.ellipse(
        [lx - rx, ly - ry, lx + rx, ly + ry],
        fill=fill_rgba,
    )
    rotated = layer.rotate(angle_deg, resample=Image.BICUBIC)
    img.paste(
        rotated,
        (int(cx - bbox_size / 2), int(cy - bbox_size / 2)),
        rotated,
    )


def draw_polygon_outline(draw, points, color, width):
    """Multi-pass stroke for a polygon so the join is rounded-ish without
    PIL having a real round-join API. We draw lines + circles at each
    vertex."""
    n = len(points)
    for i in range(n):
        a = points[i]
        b = points[(i + 1) % n]
        draw.line([a, b], fill=color, width=width)
    half = width // 2
    for x, y in points:
        draw.ellipse([x - half, y - half, x + half, y + half], fill=color)


def render(canvas_bg: bool = True) -> Image.Image:
    img = Image.new("RGBA", (SIZE, SIZE), CANVAS if canvas_bg else (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    # Diamond geometry
    top = (512, 220)
    right = (868, 512)
    bottom = (512, 804)
    left = (156, 512)

    # Upper-half fill (covers the whole diamond, then bottom triangle
    # overlays in deep-blue so the bottom half is darker).
    draw_diamond(draw, top, right, bottom, left, CORAL)
    draw.polygon([left, right, bottom], fill=CORAL_DEEP)

    # Specular shine — soft white highlight rotated -32°.
    draw_rotated_ellipse(
        img,
        cx=370,
        cy=382,
        rx=86,
        ry=26,
        angle_deg=32,  # PIL rotates CCW; SVG rotates CW. Same magnitude.
        fill_rgba=with_alpha(PAPER, 56),
    )

    # Hairline equator — slate-35%.
    draw.line(
        [(232, 512), (792, 512)],
        fill=with_alpha(SLATE, 89),
        width=6,
    )

    # Slate outline around the diamond — width 14, 75% alpha.
    draw_polygon_outline(
        draw,
        [top, right, bottom, left],
        with_alpha(SLATE, 191),
        14,
    )

    # Amber north-marker dot
    draw.ellipse([512 - 38, 296 - 38, 512 + 38, 296 + 38], fill=SAFFRON)

    # Amber south-marker dot — 70% alpha, smaller
    draw.ellipse(
        [512 - 22, 728 - 22, 512 + 22, 728 + 22],
        fill=with_alpha(SAFFRON, 179),
    )

    # Eye dots — lifted slightly above the equator
    for cx in (440, 584):
        draw.ellipse(
            [cx - 22, 438 - 22, cx + 22, 438 + 22],
            fill=SLATE,
        )

    # Catchlights — tiny white pip in each eye
    for (cx, cy) in ((446, 430), (590, 430)):
        draw.ellipse([cx - 5, cy - 5, cx + 5, cy + 5], fill=PAPER)

    return img


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    full = render(canvas_bg=True)
    full_path = OUT_DIR / "launcher.png"
    full.save(full_path, "PNG")
    print(f"wrote {full_path} ({full_path.stat().st_size} bytes)")

    fg = render(canvas_bg=False)
    fg_path = OUT_DIR / "launcher_foreground.png"
    fg.save(fg_path, "PNG")
    print(f"wrote {fg_path} ({fg_path.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
