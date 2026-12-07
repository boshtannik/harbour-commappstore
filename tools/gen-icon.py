#!/usr/bin/env python3
"""Launcher icons for «Community Apps».

The Sailfish leaf outline is shared with the other harbour-* apps; the glyph
is a download arrow entering an open tray: install from the community catalog.

    python3 tools/gen-icon.py
"""

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

SIZES = (86, 108, 128, 172)
ROOT = Path(__file__).resolve().parent.parent

# teal → cyan, distinct from the blue ledger and green translator icons.
PALETTE = ("#0e7490", "#0891b2")
ACCENT = "#164e63"

# Exact Sailfish silhouette from harbour-opencode.svg (86x86 viewBox).
LEAF_PATH = [
    ("M", (84.277, 0.4)),
    ("L", (43, 0.4)),
    ("C", ((43, 0.4), (19.417, 0.4), (0.3, 19.466), (0.3, 42.995))),
    ("L", (0.3, 84.18)),
    ("C", ((0.3, 84.18), (0.3, 84.964), (0.937, 85.6), (1.723, 85.6))),
    ("L", (43, 85.6)),
    ("C", ((43, 85.6), (66.583, 85.6), (85.7, 66.524), (85.7, 42.994))),
    ("L", (85.7, 1.82)),
    ("C", ((85.7, 1.82), (85.7, 1.035), (85.063, 0.4), (84.277, 0.4))),
]


def bezier(p0, p1, p2, p3, steps=48):
    for i in range(1, steps + 1):
        t = i / steps
        u = 1 - t
        yield (
            u**3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t**3 * p3[0],
            u**3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t**3 * p3[1],
        )


def leaf_mask(size: int) -> Image.Image:
    scale = size / 86
    points = []
    for kind, value in LEAF_PATH:
        if kind in ("M", "L"):
            points.append(value)
        else:
            points.extend(bezier(*value))
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).polygon(
        [(round(x * scale), round(y * scale)) for x, y in points], fill=255
    )
    return mask


def diagonal_gradient(size: int) -> Image.Image:
    c1 = np.array([int(PALETTE[0][i : i + 2], 16) for i in (1, 3, 5)], dtype=np.float32)
    c2 = np.array([int(PALETTE[1][i : i + 2], 16) for i in (1, 3, 5)], dtype=np.float32)
    axis = np.linspace(0, 1, size, dtype=np.float32)
    t = ((axis[:, None] + axis[None, :]) / 2)[..., None]
    pixels = (c1[None, None, :] * (1 - t) + c2[None, None, :] * t).clip(0, 255)
    return Image.fromarray(pixels.astype(np.uint8), "RGB")


def stroke_path(draw, points, width, fill):
    """Polyline with round caps and joins."""
    for a, b in zip(points, points[1:]):
        draw.line([a, b], fill=fill, width=int(round(width)))
    radius = width / 2
    for x, y in points:
        draw.ellipse([x - radius, y - radius, x + radius, y + radius], fill=fill)


def arrow_and_tray(canvas: Image.Image, s: float) -> None:
    draw = ImageDraw.Draw(canvas)
    accent = tuple(int(ACCENT[i : i + 2], 16) for i in (1, 3, 5)) + (255,)
    white = (255, 255, 255, 255)

    tray = [(0.275 * s, 0.535 * s), (0.275 * s, 0.705 * s),
            (0.725 * s, 0.705 * s), (0.725 * s, 0.535 * s)]
    shaft = [(0.5 * s, 0.275 * s), (0.5 * s, 0.505 * s)]
    head = [(0.385 * s, 0.475 * s), (0.615 * s, 0.475 * s), (0.5 * s, 0.635 * s)]

    base_width = 0.052 * s
    outline = 0.020 * s

    # Dark outline underneath keeps the glyph readable on both gradient ends.
    stroke_path(draw, tray, base_width + outline, accent)
    stroke_path(draw, shaft, base_width + outline, accent)
    draw.polygon(
        [(x + (0.5 * s - x) * outline / (0.13 * s),
          y + (0.635 * s - y) * outline / (0.16 * s)) for x, y in head],
        fill=accent,
    )

    stroke_path(draw, tray, base_width, white)
    stroke_path(draw, shaft, base_width, white)
    draw.polygon(head, fill=white)


def render(size: int) -> Image.Image:
    background = diagonal_gradient(size).convert("RGBA")
    glyph = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    arrow_and_tray(glyph, size)

    icon = Image.alpha_composite(background, glyph)
    icon.putalpha(leaf_mask(size))
    return icon


def main() -> None:
    for size in SIZES:
        target = ROOT / "icons" / f"{size}x{size}" / "harbour-commappstore.png"
        target.parent.mkdir(parents=True, exist_ok=True)
        render(size).save(target)
        print(target)


if __name__ == "__main__":
    main()
