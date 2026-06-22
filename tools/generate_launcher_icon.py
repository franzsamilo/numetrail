"""Render the launcher icons from the Sky-palette logo.

Two outputs:
  - assets/icon/launcher.png            (1024x1024 with sky-blue backdrop)
  - assets/icon/launcher_foreground.png (1024x1024 with transparent backdrop,
                                         used as the adaptive-icon foreground)

Anti-aliasing is faked by drawing at 4x then downsampling with LANCZOS, since
PIL's primitive draw ops have no built-in AA. Run from the project root:

    python tools/generate_launcher_icon.py
"""

from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw

# Sky palette — keep in sync with lib/design/colors.dart.
CANVAS = (0xEE, 0xF4, 0xFA, 255)       # AppColors.canvas
CORAL = (0x3B, 0x82, 0xF6, 255)        # AppColors.coral (blue-500)
CORAL_DEEP = (0x1E, 0x40, 0xAF, 255)   # AppColors.coralDeep (blue-800)
SAFFRON = (0xFC, 0xD3, 0x4D, 255)      # AppColors.saffron (amber-300)
SLATE = (0x0F, 0x17, 0x2A, 255)        # AppColors.textOnPaper (slate-900)

SCALE = 4
SIZE = 1024
RENDER = SIZE * SCALE


def _alpha(color: tuple[int, int, int, int], opacity: float) -> tuple[int, int, int, int]:
    return (color[0], color[1], color[2], int(round(255 * opacity)))


def _diamond(cx: int, cy: int, half: int) -> list[tuple[int, int]]:
    return [(cx, cy - half), (cx + half, cy), (cx, cy + half), (cx - half, cy)]


def _draw_design(img: Image.Image, *, fill_background: bool) -> None:
    """Paints the compass-diamond design centered on `img`.

    With `fill_background=True` the entire canvas is filled with the sky
    color (used for the launcher.png). With it False the canvas stays
    transparent (used for the adaptive-icon foreground).
    """
    draw = ImageDraw.Draw(img, "RGBA")
    s = SCALE

    if fill_background:
        draw.rectangle([0, 0, RENDER, RENDER], fill=CANVAS)

    # Diamond geometry — matches the SVG (corners at 220 / 868 / 804 / 156
    # on the 1024 canvas).
    cx = 512 * s
    top = 220 * s
    right = 868 * s
    bottom = 804 * s
    left = 156 * s

    # Top half — blue-500.
    draw.polygon(
        [(cx, top), (right, 512 * s), (left, 512 * s)],
        fill=CORAL,
    )
    # Bottom half — blue-800.
    draw.polygon(
        [(left, 512 * s), (right, 512 * s), (cx, bottom)],
        fill=CORAL_DEEP,
    )

    # Slate equator hairline (35% opacity).
    eq_color = _alpha(SLATE, 0.35)
    draw.line(
        [(232 * s, 512 * s), (792 * s, 512 * s)],
        fill=eq_color,
        width=6 * s,
    )

    # Slate diamond outline (75% opacity). Drawn as a closed polygon stroke.
    outline_color = _alpha(SLATE, 0.75)
    outline_width = 14 * s
    draw.line(
        [
            (cx, top),
            (right, 512 * s),
            (cx, bottom),
            (left, 512 * s),
            (cx, top),
        ],
        fill=outline_color,
        width=outline_width,
        joint="curve",
    )

    # Amber north pip.
    pip_r = 38 * s
    draw.ellipse(
        [
            (cx - pip_r, 296 * s - pip_r),
            (cx + pip_r, 296 * s + pip_r),
        ],
        fill=SAFFRON,
    )

    # Two slate eye dots.
    eye_r = 22 * s
    for ex in (440 * s, 584 * s):
        draw.ellipse(
            [
                (ex - eye_r, 448 * s - eye_r),
                (ex + eye_r, 448 * s + eye_r),
            ],
            fill=SLATE,
        )


def render(path: Path, *, fill_background: bool) -> None:
    big = Image.new("RGBA", (RENDER, RENDER), (0, 0, 0, 0))
    _draw_design(big, fill_background=fill_background)
    out = big.resize((SIZE, SIZE), Image.LANCZOS)
    path.parent.mkdir(parents=True, exist_ok=True)
    out.save(path, "PNG")
    print(f"wrote {path}  ({out.size[0]}x{out.size[1]})")


def main() -> None:
    root = Path(__file__).resolve().parent.parent
    render(root / "assets" / "icon" / "launcher.png", fill_background=True)
    render(
        root / "assets" / "icon" / "launcher_foreground.png",
        fill_background=False,
    )


if __name__ == "__main__":
    main()
