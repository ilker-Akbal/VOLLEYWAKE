"""Bake VOLLEYWAKE's theme atlas and original event cues from the cosmetic catalog.

Python 3.10+ and Pillow. No remote files, stock art, audio input or runtime synthesis.
"""

import json
import math
import struct
import wave
from pathlib import Path

from PIL import Image, ImageColor, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
CELL = 128
AA = 3
EVENTS = ("perfect_catch", "perfect_return", "reaction", "victory")
# Root pitch, harmonic intervals, oscillator blend and note decay are designed per suit.
SCORES = (
    (191, (0, 5, 10), 0.56, 0.135),
    (467, (0, 7, 14), 0.10, 0.20),
    (138, (0, 3, 10), 0.72, 0.22),
    (312, (0, 4, 7), 0.18, 0.25),
    (238, (0, 6, 11), 0.74, 0.085),
    (292, (0, 2, 9), 0.86, 0.07),
    (249, (0, 6, 13), 0.43, 0.19),
    (353, (0, 7, 12), 0.27, 0.23),
    (181, (0, 1, 7), 0.64, 0.105),
    (326, (0, 5, 9), 0.19, 0.20),
    (203, (0, 3, 8), 0.33, 0.21),
    (165, (0, 6, 10), 0.52, 0.19),
    (378, (0, 4, 9), 0.16, 0.14),
)


def rgb(value):
    return ImageColor.getrgb("#" + value)


def mix(a, b, v):
    return tuple(round(x * (1 - v) + y * v) for x, y in zip(a, b))


class Tile:
    def __init__(self, theme, spec):
        self.im = Image.new("RGBA", (CELL * AA, CELL * AA))
        self.pen = ImageDraw.Draw(self.im)
        self.i = theme
        self.base = rgb(spec["color"])
        self.lit = rgb(spec["accent"])
        self.deep = mix(self.base, (5, 11, 23), 0.75)
        self.hi = mix(self.lit, (255, 255, 250), 0.70)

    def points(self, p):
        return [(round(x * AA), round(y * AA)) for x, y in p]

    def line(self, p, color, w=2):
        self.pen.line(
            self.points(p), fill=color, width=max(1, round(w * AA)), joint="curve"
        )

    def poly(self, p, color, edge=None, w=1.5):
        self.pen.polygon(self.points(p), fill=color)
        if edge:
            self.line([*p, p[0]], edge, w)

    def ellipse(self, x, y, rx, ry, color, edge=None, w=1):
        self.pen.ellipse(
            self.points(((x - rx, y - ry), (x + rx, y + ry))),
            fill=color,
            outline=edge,
            width=max(1, round(w * AA)),
        )

    def arc(self, x, y, rx, ry, start, end, color, w=2):
        self.pen.arc(
            self.points(((x - rx, y - ry), (x + rx, y + ry))),
            start,
            end,
            fill=color,
            width=max(1, round(w * AA)),
        )

    def radial(self, a, pts):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        return [(64 + x * c - y * s, 64 + x * s + y * c) for x, y in pts]

    def jewel(self, pts):
        mid = tuple(sum(p[k] for p in pts) / len(pts) for k in (0, 1))
        fills = (self.lit, self.base, self.deep, mix(self.base, self.deep, 0.45))
        for n, v in enumerate(pts):
            self.poly((v, pts[(n + 1) % len(pts)], mid), fills[n % 4])
        self.line([*pts, pts[0]], self.hi, 1.6)

    def core(self):
        b, g, d, h = self.base, self.lit, self.deep, self.hi
        if self.i == 0:
            self.poly(
                [
                    (20, 80),
                    (35, 56),
                    (30, 34),
                    (50, 50),
                    (67, 9),
                    (77, 38),
                    (95, 23),
                    (89, 62),
                    (103, 51),
                    (106, 83),
                    (84, 111),
                    (47, 112),
                ],
                d,
                b,
                3,
            )
            self.jewel(
                [(38, 83), (57, 54), (61, 68), (74, 39), (87, 77), (75, 99), (58, 106)]
            )
        elif self.i == 1:
            for a in range(-90, 270, 60):
                self.poly(
                    self.radial(a, [(4, -4), (39, -4), (51, 0), (37, 4), (4, 4)]), b, h
                )
                for side in (-1, 1):
                    self.line(
                        self.radial(a, [(19, 0), (31, 12 * side), (42, 14 * side)]),
                        g,
                        3,
                    )
            self.jewel(
                self.radial(
                    -90, [(18, 0), (8, 15), (-10, 14), (-18, 0), (-8, -15), (10, -14)]
                )
            )
        elif self.i == 2:
            self.ellipse(67, 63, 31, 33, d, b, 3)
            self.arc(66, 62, 25, 25, 30, 317, g, 3)
            self.ellipse(68, 59, 17, 18, (9, 9, 26))
            self.line(
                [
                    (11, 86),
                    (32, 72),
                    (61, 64),
                    (92, 55),
                    (113, 40),
                    (105, 54),
                    (84, 68),
                    (44, 77),
                    (18, 88),
                ],
                g,
                4,
            )
            self.ellipse(30, 36, 4, 4, h)
            self.ellipse(95, 87, 3, 3, b)
        elif self.i == 3:
            self.poly(
                [
                    (19, 40),
                    (43, 56),
                    (48, 27),
                    (64, 46),
                    (81, 17),
                    (87, 52),
                    (109, 37),
                    (94, 85),
                    (76, 98),
                    (64, 115),
                    (51, 99),
                    (33, 86),
                ],
                d,
                g,
                3,
            )
            self.jewel([(31, 49), (62, 65), (47, 82)])
            self.jewel([(96, 48), (82, 82), (67, 66)])
            self.jewel([(64, 53), (78, 76), (64, 101), (50, 76)])
        elif self.i == 4:
            for a in (0, 90, 180, 270):
                self.line(
                    self.radial(a, [(25, -28), (35, -28), (40, -15), (50, -17)]), b, 4
                )
            self.poly(
                [(73, 10), (29, 70), (57, 67), (44, 116), (103, 48), (74, 53)], d, h, 3
            )
            self.poly([(73, 13), (44, 65), (69, 59), (50, 101), (95, 54), (69, 62)], g)
        elif self.i == 5:
            self.poly(
                [
                    (20, 39),
                    (37, 24),
                    (77, 24),
                    (88, 36),
                    (105, 36),
                    (105, 59),
                    (96, 65),
                    (96, 83),
                    (80, 99),
                    (64, 106),
                    (46, 99),
                    (46, 88),
                    (27, 88),
                    (21, 69),
                ],
                d,
                b,
                3,
            )
            self.poly([(30, 51), (57, 58), (58, 68), (41, 65)], g)
            self.poly([(69, 59), (97, 49), (89, 63), (68, 69)], h)
            self.line([(42, 38), (52, 31), (73, 31)], b, 2)
            for k in range(3):
                self.line([(54 + k * 7, 85), (55 + k * 7, 96 - (k % 2) * 5)], b, 2.5)
        elif self.i == 6:
            self.poly(
                [
                    (12, 47),
                    (53, 14),
                    (82, 27),
                    (66, 40),
                    (53, 33),
                    (29, 53),
                    (42, 68),
                    (29, 80),
                ],
                d,
                b,
                4,
            )
            self.poly(
                [
                    (115, 80),
                    (76, 114),
                    (45, 101),
                    (61, 87),
                    (75, 95),
                    (99, 75),
                    (86, 61),
                    (99, 49),
                ],
                d,
                g,
                4,
            )
            self.poly([(86, 26), (52, 61), (72, 59), (42, 100), (81, 61), (63, 67)], h)
        elif self.i == 7:
            for k in range(12):
                a = -90 + k * 30
                tip = 54 if k % 2 == 0 else 44
                self.poly(
                    self.radial(a, [(31, -5), (tip, -6), (tip - 6, 3), (31, 6)]),
                    g if k % 2 == 0 else b,
                )
            self.ellipse(64, 64, 33, 33, d, g, 3)
            self.jewel([(64, 34), (88, 53), (81, 78), (64, 91), (47, 79), (40, 52)])
        elif self.i == 8:
            for x, y in (
                (64, 35),
                (40, 52),
                (88, 52),
                (40, 81),
                (88, 81),
                (64, 97),
                (64, 66),
            ):
                pts = [
                    (
                        x + 14 * math.cos(k * math.pi / 3),
                        y + 14 * math.sin(k * math.pi / 3),
                    )
                    for k in range(6)
                ]
                self.poly(pts, b if (x, y) == (64, 66) else d, g, 2)
                self.ellipse(x, y, 4, 4, h if x == 64 else b)
        elif self.i == 9:
            for s in (-1, 1):
                self.poly(
                    [
                        (64 + s * x, y)
                        for x, y in [
                            (10, 47),
                            (49, 22),
                            (43, 51),
                            (27, 59),
                            (43, 54),
                            (32, 74),
                            (14, 83),
                        ]
                    ],
                    d,
                    b,
                    3,
                )
                self.line([(64 + s * 17, 59), (64 + s * 34, 47)], g, 2)
            self.jewel([(64, 24), (85, 47), (77, 85), (64, 107), (51, 85), (43, 47)])
        elif self.i == 10:
            self.ellipse(62, 64, 43, 43, d, b, 4)
            self.ellipse(75, 53, 31, 31, (15, 17, 29))
            self.arc(62, 64, 45, 45, 65, 229, g, 4)
            self.line([(12, 88), (51, 73), (79, 65), (117, 46)], g, 3)
            self.ellipse(35, 32, 5, 5, h)
        elif self.i == 11:
            self.jewel([(20, 57), (35, 39), (58, 74), (41, 91)])
            self.jewel([(79, 46), (112, 34), (98, 79), (71, 96)])
            self.jewel([(53, 9), (76, 42), (73, 77), (61, 115), (41, 69)])
            self.poly(
                [
                    (52, 22),
                    (61, 53),
                    (56, 70),
                    (64, 64),
                    (61, 93),
                    (69, 59),
                    (62, 63),
                    (67, 49),
                ],
                h,
            )
        else:
            self.jewel([(66, 15), (105, 59), (63, 91), (26, 55)])
            self.line([(61, 88), (48, 103), (48, 94), (34, 111)], g, 4)
            self.line([(74, 82), (72, 104), (83, 97)], b, 3)

    def guard(self):
        # Only small interior marks, never the warning boundary or the shield endpoints.
        n = 3 + self.i % 4
        for j in range(n):
            x = 25 + j * 78 / max(1, n - 1)
            y = 74 - (j / (n - 1) - 0.5) ** 2 * 44
            if self.i % 3 == 0:
                self.poly(
                    [(x - 7, y), (x, y - 13), (x + 5, y - 4), (x + 10, y)],
                    self.base,
                    self.lit,
                )
            elif self.i % 3 == 1:
                self.line(
                    [(x - 8, y + 4), (x - 1, y - 5), (x + 6, y + 2)], self.base, 3
                )
                self.ellipse(x, y - 9, 2, 2, self.hi)
            else:
                self.poly(
                    [(x - 8, y - 5), (x + 2, y - 10), (x + 10, y - 4), (x - 1, y + 3)],
                    self.deep,
                    self.lit,
                )

    def trail(self):
        b, g = self.base, self.lit
        i = self.i
        if i in (0, 7):
            for k in range(3):
                self.poly(
                    [
                        (106, 63 + k * 3),
                        (65, 54 + k * 8),
                        (11 + k * 11, 49 + k * 10),
                        (62, 65 + k * 4),
                    ],
                    b if k % 2 else g,
                )
        elif i == 1:
            self.line([(12, 64), (108, 64)], b, 3)
            for x in (25, 45, 65, 85):
                for dy in (-8, 8):
                    self.line([(x, 64 + dy), (x + 11, 64)], g, 2)
        elif i in (2, 10):
            self.line([(13, 69), (45, 61), (78, 68), (107, 63)], b, 2)
            for x, r in ((26, 5), (50, 7), (78, 9)):
                self.arc(x, 63, r + 2, r, 26 + i * 6, 275 + i * 4, g, 2)
        elif i in (3, 9, 12):
            for side in (-1, 1):
                self.line(
                    [
                        (12, 64 + 14 * side),
                        (41, 64 + 5 * side),
                        (69, 64 + 10 * side),
                        (109, 64 + 2 * side),
                    ],
                    b if side < 0 else g,
                    3,
                )
            if i == 12:
                self.poly([(34, 56), (51, 59), (35, 67)], g)
        elif i in (4, 6):
            for sign in (-1, 1):
                self.line(
                    [
                        (9, 64 + sign * 7),
                        (32, 64 - sign * 6),
                        (44, 64 + sign * 6),
                        (69, 64 - sign * 11),
                        (78, 64 + sign * 3),
                        (107, 64),
                    ],
                    b if sign < 0 else g,
                    2.8,
                )
        elif i in (5, 8):
            for j in range(4):
                x = 16 + j * 22
                self.line([(x, 64), (x + 8, 59 - j % 2 * 3), (x + 15, 62)], b, 2.8)
                self.poly([(x + 2, 68), (x + 9, 68), (x + 12, 72), (x + 3, 72)], g)
        else:
            for j in range(4):
                x = 16 + j * 22
                self.poly(
                    [(x, 65), (x + 18, 55 + j % 2 * 8), (x + 11, 70)], b if j % 2 else g
                )

    def burst(self, event):
        b, g = self.base, self.lit
        n = (5, 6, 3, 5, 4, 4, 4, 8, 6, 5, 3, 7, 4)[self.i]
        # Per-theme stamp: thorns, vanes, diamonds, or linked orbit gates.
        style = self.i % 4
        for j in range(n):
            a = -90 + j * 360 / n + (10 if event == 3 else 0)
            if event == 2:
                shape = [(22, -5), (32, -8), (42, 0), (31, 6)]
            elif event == 3:
                shape = [(24, -4), (40, -5), (52, -1), (38, 4)]
            elif event == 4:
                shape = [(18, -3), (33, -7), (38, 4), (51, 0)]
            else:
                shape = [(26, -6), (34, -9), (47, 0), (34, 8)]
            pts = self.radial(a, shape)
            if style == 0:
                self.poly(pts, b, g)
            elif style == 1:
                self.line(pts, g, 2.3)
            elif style == 2:
                self.arc(64, 64, 38, 30, a, a + 31, g, 3)
            else:
                self.line(pts[:3], b, 3)
                self.ellipse(*pts[-1], 2, 2, g)
            if event == 4:
                self.line(self.radial(a, [(13, 0), (24, 4), (29, -3), (42, 1)]), b, 2)
        if event == 2:
            self.arc(64, 64, 25, 25, -115, 128, b, 2)
        elif event == 3:
            self.arc(64, 64, 31, 24, 45, 166, g, 2)
        elif event == 5:
            self.jewel([(64, 41), (77, 62), (64, 87), (51, 62)])
            self.arc(64, 64, 48, 48, 36, 144, g, 2)
            self.arc(64, 64, 48, 48, 215, 320, b, 2)


def audio(theme, stage, dst):
    hz, intervals, edge, decay = SCORES[theme]
    seq = ((0, 2), (2, 0), (0, 1, 2), (0, 1, 2, 1))[stage]
    beat = (0.046, 0.039, 0.052, 0.090)[stage]
    rate = 22050
    length = beat * (len(seq) - 1) + decay * 1.7
    out = []
    for s in range(round(length * rate)):
        t = s / rate
        value = 0
        for n, key in enumerate(seq):
            dt = t - n * beat
            if dt < 0:
                continue
            freq = hz * 2 ** ((intervals[key] + (7 if stage == 1 else 0)) / 12)
            phase = math.tau * freq * dt
            env = min(1, dt / 0.008) * math.exp(-dt / (decay * 0.39))
            bend = 0.16 * math.sin(phase * 0.5) * math.exp(-dt * 12)
            value += env * (
                math.sin(phase + bend)
                + edge * 0.48 * math.sin(phase * 2 + 0.4)
                + (0.15 + 0.19 * (1 - edge)) * math.sin(phase * 3.01)
            )
        out.append(value * min(1, max(0, (length - t) / 0.014)))
    norm = 14200 / max(0.01, max(abs(x) for x in out))
    with wave.open(str(dst), "wb") as f:
        f.setparams((1, 2, rate, 0, "NONE", "not compressed"))
        f.writeframes(
            struct.pack("<" + "h" * len(out), *(round(x * norm) for x in out))
        )


def main():
    code = (ROOT / "resources/balance/economy.tres").read_text(encoding="utf8")
    specs = json.loads(code.split("cosmetics = ", 1)[1].split("\nachievements", 1)[0])
    rows = sorted(
        (
            (v["theme"], k, v)
            for k, v in specs.items()
            if v["slot"] == "core" and "theme" in v
        )
    )
    assert [i for i, _, _ in rows] == list(range(13))
    sheet = Image.new("RGBA", (7 * CELL, len(rows) * CELL))
    sound_dir = ROOT / "assets/audio/themes"
    sound_dir.mkdir(parents=True, exist_ok=True)
    for i, key, spec in rows:
        for n in range(7):
            t = Tile(i, spec)
            if n == 0:
                t.core()
            elif n == 1:
                t.trail()
            elif n == 6:
                t.guard()
            else:
                t.burst(n)
            sheet.paste(
                t.im.resize((CELL, CELL), Image.Resampling.LANCZOS),
                (n * CELL, i * CELL),
            )
        for e, event in enumerate(EVENTS):
            audio(i, e, sound_dir / (key + "_" + event + ".wav"))
    sheet.save(ROOT / "assets/art/premium_themes.png", optimize=True)
    # Keep the native projectile bodies and their trails in one Canvas texture batch.
    projectiles = ROOT / "assets/art/projectiles.png"
    with Image.open(projectiles) as existing:
        if existing.width != 1872 or existing.height not in (810, 810 + CELL):
            raise ValueError("Unexpected Phase 6 projectile atlas geometry")
        combined = Image.new("RGBA", (1872, 810 + CELL))
        combined.paste(existing.crop((0, 0, 1872, 810)))
    for row, _, _ in rows:
        combined.paste(
            sheet.crop((CELL, row * CELL, 2 * CELL, (row + 1) * CELL)),
            (row * CELL, 810),
        )
    combined.save(projectiles, optimize=True)
    print("Baked 13 original core designs, 78 presentation tiles and 52 event cues.")


if __name__ == "__main__":
    main()
