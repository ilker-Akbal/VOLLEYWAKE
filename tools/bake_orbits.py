"""Paint ten original, static orbit horizons. A single atlas keeps arena scenery off the physics thread."""

from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

CELL = 320
PALETTES = (
    (64, 166, 150),
    (198, 104, 63),
    (104, 154, 201),
    (109, 160, 83),
    (66, 147, 180),
    (175, 141, 68),
    (143, 104, 185),
    (109, 98, 166),
    (156, 119, 86),
    (93, 141, 167),
)


def cloud(rng, size):
    total = np.zeros((size, size))
    for n, weight in ((4, 0.38), (9, 0.27), (19, 0.19), (38, 0.10), (77, 0.06)):
        tile = Image.fromarray(rng.integers(0, 255, (n, n), dtype=np.uint8))
        total += (
            np.asarray(tile.resize((size, size), Image.Resampling.BICUBIC))
            / 255
            * weight
        )
    return total


def orbit(index):
    rng = np.random.default_rng(60171 + index)
    y, x = np.mgrid[0:CELL, 0:CELL] / CELL
    color = np.array(PALETTES[index])
    mist = cloud(rng, CELL)
    angle = index * 0.67 + 0.32
    ribbon = np.exp(
        -(
            (
                (x - 0.5) * np.cos(angle)
                + (y - 0.35) * np.sin(angle)
                + 0.16 * (mist - 0.5)
            )
            ** 2
        )
        / 0.044
    )
    center = np.minimum(1, ((x - 0.5) ** 2 + (y - 0.5) ** 2) * 6 + 0.14)
    image = (
        np.array([4, 11, 21])
        + color[None, None, :]
        * ((0.02 + 0.38 * np.maximum(0, mist - 0.24) * ribbon) * center)[:, :, None]
    )
    px, py = (
        (0.19, 0.13),
        (0.89, 0.22),
        (0.77, 0.07),
        (0.09, 0.32),
        (0.89, 0.12),
        (0.15, 0.10),
        (0.83, 0.18),
        (0.11, 0.12),
        (0.91, 0.33),
        (0.79, 0.09),
    )[index]
    radius = 0.10 + 0.022 * (index % 4)
    dx = (x - px) / radius
    dy = (y - py) / radius
    dist = dx * dx + dy * dy
    dz = np.sqrt(np.maximum(0, 1 - dist))
    light = np.maximum(0, dx * -0.72 + dy * -0.58 + dz * 0.1)
    rock = 0.15 + 0.85 * mist + 0.15 * np.sin(44 * dy + mist * 12)
    planet = (
        np.array([5, 13, 24]) + color[None, None, :] * (light * rock * 0.52)[:, :, None]
    )
    image = np.where((dist < 1)[:, :, None], planet, image)
    rim = np.exp(-(((np.sqrt(dist) - 1) / 0.036) ** 2)) * np.maximum(
        0, (-dx - dy) * 0.62
    )
    image += rim[:, :, None] * color * 0.50
    im = Image.fromarray(np.clip(image, 0, 255).astype(np.uint8))
    draw = ImageDraw.Draw(im)
    for _ in range(175):
        a, b = rng.integers(CELL, size=2)
        if dist[b, a] < 1:
            continue
        v = int(rng.integers(27, 91))
        draw.point((a, b), fill=(v, int(v * 1.14), int(v * 1.28)))
        if v > 88:
            draw.line((a - 2, b, a + 2, b), fill=(v // 2, v // 2, v // 2 + 8))
            draw.point((a, b), fill=(147, 164, 173))
    return im


if __name__ == "__main__":
    atlas = Image.new("RGB", (CELL * 5, CELL * 2))
    for i in range(10):
        atlas.paste(orbit(i), (i % 5 * CELL, i // 5 * CELL))
    atlas.save(
        Path(__file__).resolve().parents[1] / "assets/art/orbit_horizons.webp",
        lossless=True,
        method=6,
    )
