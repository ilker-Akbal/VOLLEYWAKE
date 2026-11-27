"""Bake static world composites, the sky and eight animation poses per impact from original art."""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

from bake_orbits import PALETTES

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets/art"
CELL = 128
FRAMES = 8


def sky():
    y, x = np.mgrid[0:640, 0:360]
    u, v = x / 359, y / 639
    halo = np.exp(-5 * np.hypot((u - 0.53) * 1.05, (v - 0.46) * 0.88))
    horizon = np.exp(-9 * np.abs(v - 0.51 - 0.11 * u))
    grain = np.random.default_rng(101).uniform(-0.005, 0.005, size=u.shape)
    rgb = np.array([0.025, 0.052, 0.086]) + halo[..., None] * [0.027, 0.103, 0.110]
    rgb += horizon[..., None] * [0.004, 0.010, 0.013] + grain[..., None]
    Image.fromarray(np.uint8(rgb * 255)).save(
        ART / "sky_baked.webp", lossless=True, method=6
    )


def worlds():
    base = (
        Image.open(ART / "arena_grid.png")
        .convert("RGBA")
        .resize((500, 560), Image.Resampling.LANCZOS)
    )
    horizons = Image.open(ART / "orbit_horizons.webp").convert("RGB")
    atlas = Image.new("RGBA", (2500, 1120))
    for index, tint in enumerate(PALETTES):
        x, y = (index % 5) * 320, (index // 5) * 320
        tile = base.copy()
        image = horizons.crop((x, y, x + 320, y + 320)).resize(
            (474, 529), Image.Resampling.LANCZOS
        )
        tile.paste(image, (13, 15))
        brush = ImageDraw.Draw(tile)
        # Hull bearings stay still so they read under fast enemy motion.
        ink = tuple(int(12 + value * 0.14) for value in tint)
        sides = 3 + index % 6
        for radius in (214, 192):
            pts = [
                (
                    250 + radius * math.cos(i * math.tau / sides + index * 0.37),
                    280 + radius * math.sin(i * math.tau / sides + index * 0.37),
                )
                for i in range(sides)
            ]
            brush.line(pts + [pts[0]], fill=ink, width=1)
        for i in range(12):
            a = math.tau * i / 12
            brush.line(
                [
                    (250 + math.cos(a) * 224, 280 + math.sin(a) * 224),
                    (250 + math.cos(a) * 228, 280 + math.sin(a) * 228),
                ],
                fill=ink,
                width=1,
            )
        atlas.paste(tile, ((index % 5) * 500, (index // 5) * 560))
    atlas.save(ART / "combat_worlds.webp", lossless=True, method=6)


def impact(row, frame):
    # Work at 2x, then downsample with straight alpha and a two-pixel gutter.
    width = CELL * 2
    image = Image.new("RGBA", (width, width))
    draw = ImageDraw.Draw(image)
    t = frame / (FRAMES - 1)

    def pt(x, y):
        return ((x + 64) * 2, (y + 64) * 2)

    def ring(r, color, stroke, start=0, end=360):
        draw.arc(
            [pt(-r, -r), pt(r, r)],
            start,
            end,
            fill=color,
            width=max(2, int(stroke * 2)),
        )

    def poly(points, color):
        draw.polygon([pt(x, y) for x, y in points], fill=color)

    if row == 0:
        ring(55, (255, 255, 255, 255), 8 - 6 * t)
    elif row == 1:
        poly([(-52, 0), (28, -12), (54, 0), (28, 12)], (255, 255, 255, 255))
    elif row in (2, 3, 4):
        boss = row == 4
        plasma = row == 2
        radius = 15 + 40 * (1 - (1 - t) ** 2)
        outside = (
            (255, 115, 172)
            if plasma
            else ((255, 196, 104) if boss else (255, 144, 100))
        )
        for k in range(4 if boss else 3):
            ang = 360 * k / (4 if boss else 3) + 18 * t
            ring(
                radius,
                (*outside, int(245 - 126 * t)),
                6 - 4 * t,
                ang,
                ang + 63 - 15 * t,
            )
        for k in range(8 if boss else 5):
            a = math.tau * k / (8 if boss else 5) + 0.24
            along = complex(math.cos(a), math.sin(a))
            side = along * 1j
            s = 7 + 17 * (1 - t)
            p = along * (10 + radius * 0.50)
            poly(
                [
                    ((p + along * s).real, (p + along * s).imag),
                    ((p + side * 4).real, (p + side * 4).imag),
                    ((p - along * s * 0.5).real, (p - along * s * 0.5).imag),
                    ((p - side * 4).real, (p - side * 4).imag),
                ],
                (*outside, int(255 - 160 * t)),
            )
        if plasma or boss:
            core = max(2, 28 * (1 - t))
            poly(
                [
                    (-core * 1.5, 0),
                    (-core * 0.35, -core * 0.35),
                    (0, -core),
                    (core * 0.35, -core * 0.35),
                    (core * 1.5, 0),
                    (core * 0.35, core * 0.35),
                    (0, core),
                    (-core * 0.35, core * 0.35),
                ],
                (255, 247, 219, int(255 - 170 * t)),
            )
    elif row == 5:
        ring(25 + 30 * t, (205, 229, 255, 235), 5 - 3 * t)
        ring(16 + 25 * t, (109, 164, 247, 180), 3)
    elif row == 6:
        for k in range(4):
            a = k * math.pi / 2 + t * 0.38

            def xy(r, shift=0):
                return (
                    r * math.cos(a) - shift * math.sin(a),
                    r * math.sin(a) + shift * math.cos(a),
                )

            poly(
                [xy(0), xy(14, 5), xy(36 + 10 * (1 - t)), xy(14, -5)],
                (255, 252, 225, 240),
            )
    return image.resize((CELL, CELL), Image.Resampling.LANCZOS)


def effects():
    sheet = Image.new("RGBA", (FRAMES * CELL, 7 * CELL))
    for row in range(7):
        for n in range(FRAMES):
            sheet.paste(impact(row, n), (n * CELL, row * CELL))
    sheet.save(ART / "combat_impacts.png", optimize=True)


if __name__ == "__main__":
    sky()
    worlds()
    effects()
