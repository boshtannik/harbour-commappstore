#!/usr/bin/env python3
"""Launcher icons for «Community Apps».

The Sailfish leaf outline is shared with the other harbour-* apps; the glyph
is a download arrow entering an open tray: install from the community catalog.

The background is a diagonal gradient picked from PALETTES by seed, so a seed
always produces the same icon. --drafts writes ten launcher variants (icons
plus .desktop files) for choosing a new colour on the device.

    python3 tools/gen-icon.py                 # shipping icon, current teal
    python3 tools/gen-icon.py --seed 9        # shipping icon, another palette
    python3 tools/gen-icon.py --drafts        # ten variants in icon-drafts/
"""

import argparse
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

SIZES = (86, 108, 128, 172)
ROOT = Path(__file__).resolve().parent.parent

# Palette pairs for the diagonal background. Seed 0 / no --seed keeps the
# shipping teal -> cyan icon; the rest are shared with the other harbour apps.
PALETTES = [
    ("#0e7490", "#0891b2"),  # teal -> cyan (shipping)
    ("#2563eb", "#4f46e5"),
    ("#7c3aed", "#be185d"),
    ("#0f766e", "#065f46"),
    ("#b45309", "#9a3412"),
    ("#1d4ed8", "#0f172a"),
    ("#a3e635", "#0d9488"),
    ("#2d18b4", "#d610e5"),
    ("#0891b2", "#0e7490"),
    ("#dc2626", "#7f1d1d"),
    ("#475569", "#0f172a"),
]
DEFAULT_PALETTE = PALETTES[0]

# Dark outline behind the white glyph, readable on every gradient end.
PALETTE_ACCENT = "#164e63"

# Ten fixed seeds that resolve to ten different palettes. Reproducible, but
# still "random" from the generator's point of view.
DRAFT_SEEDS = (1, 2, 3, 5, 7, 9, 13, 14, 17, 19)

FONT_CANDIDATES = (
    "/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/liberation/LiberationSans-Bold.ttf",
)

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


def palette_for_seed(seed: int):
    return random.Random(seed).choice(PALETTES)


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


def diagonal_gradient(size: int, palette) -> Image.Image:
    c1 = np.array([int(palette[0][i : i + 2], 16) for i in (1, 3, 5)], dtype=np.float32)
    c2 = np.array([int(palette[1][i : i + 2], 16) for i in (1, 3, 5)], dtype=np.float32)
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
    accent = tuple(int(PALETTE_ACCENT[i : i + 2], 16) for i in (1, 3, 5)) + (255,)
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


def render(size: int, palette) -> Image.Image:
    background = diagonal_gradient(size, palette).convert("RGBA")
    glyph = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    arrow_and_tray(glyph, size)

    icon = Image.alpha_composite(background, glyph)
    icon.putalpha(leaf_mask(size))
    return icon


def write_final(palette) -> None:
    for size in SIZES:
        target = ROOT / "icons" / f"{size}x{size}" / "harbour-commappstore.png"
        target.parent.mkdir(parents=True, exist_ok=True)
        render(size, palette).save(target)
        print(target)


def draft_desktop(icon_id: str, index: int, palette) -> str:
    return (
        "[Desktop Entry]\n"
        "Type=Application\n"
        f"Name=Variant {index}\n"
        f"Name[ru]=Вариант {index}\n"
        f"Comment=Draft palette {palette[0]} → {palette[1]}\n"
        f"Comment[ru]=Вариант иконки: {palette[0]} → {palette[1]}\n"
        f"Icon={icon_id}\n"
        "Exec=harbour-commappstore\n"
        "\n[X-Sailjail]\nSandboxing=Disabled\n"
    )


def contact_sheet(path: Path, entries) -> None:
    """One image with all draft palettes, for comparing colours quickly."""
    cell = 180
    pad = 16
    sheet = Image.new(
        "RGB", (cell * len(entries) + pad * (len(entries) + 1), cell + 2 * pad), "white"
    )
    font_path = next((p for p in FONT_CANDIDATES if Path(p).exists()), None)
    font = ImageFont.truetype(font_path, 15) if font_path else None
    draw = ImageDraw.Draw(sheet)

    for i, (icon_id, palette) in enumerate(entries):
        x = pad + i * (cell + pad)
        sheet.paste(render(cell, palette).convert("RGB"), (x, pad))
        if font:
            draw.text(
                (x + cell / 2, cell + pad - 4),
                f"{i + 1}: {palette[0]} → {palette[1]}",
                font=font,
                fill="#0f172a",
                anchor="mt",
            )

    path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(path)
    print(path)


def write_drafts() -> None:
    entries = []
    for index, seed in enumerate(DRAFT_SEEDS, start=1):
        icon_id = f"harbour-commappstore-draft{index}"
        palette = palette_for_seed(seed)
        folder = ROOT / "icon-drafts" / icon_id

        for size in SIZES:
            target = folder / f"{size}x{size}" / f"{icon_id}.png"
            target.parent.mkdir(parents=True, exist_ok=True)
            render(size, palette).save(target)

        (folder / f"{icon_id}.desktop").write_text(
            draft_desktop(icon_id, index, palette), encoding="utf-8"
        )
        print(f"{icon_id}: {palette[0]} -> {palette[1]}")
        entries.append((icon_id, palette))

    contact_sheet(ROOT / "icon-drafts" / "contact.png", entries)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--final", action="store_true", help="write the shipping icon")
    parser.add_argument("--drafts", action="store_true", help="write ten preview variants")
    parser.add_argument(
        "--seed",
        type=int,
        default=None,
        help="palette seed for the shipping icon; omit to keep the current teal",
    )
    args = parser.parse_args()

    if not args.final and not args.drafts:
        args.final = True

    if args.final:
        palette = DEFAULT_PALETTE if args.seed is None else palette_for_seed(args.seed)
        write_final(palette)

    if args.drafts:
        write_drafts()


if __name__ == "__main__":
    main()
