"""Draw the Phase 7 vector identity, store illustrations and native icon candidates.

All coordinates are project artwork. Only the institutional caption face is a font.
Wordmarks and marketing captions are converted to paths in the exported SVGs.
"""

import argparse
import io
import json
import math
import shutil
import sys
from functools import lru_cache
from html import escape
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PRIVATE_RENDERER = ROOT / "build/phase-7/brand-renderer"
if PRIVATE_RENDERER.is_dir():
    sys.path.insert(0, str(PRIVATE_RENDERER))
import resvg_py
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.ttLib import TTFont
from PIL import Image, ImageChops

MARKET = ROOT / "marketing"
INK, DEEP, TEAL = "#0b1420", "#102d38", "#55e8d0"
GOLD, CORAL, PAPER = "#ffd071", "#ff716a", "#f5f2e8"
ICE, STEEL, FADE = "#d1fff3", "#376171", "#8aabb1"
MOTIFS = (
    ("catch-shield", "Orbital shield", "Yörünge kalkanı"),
    ("turn-salvo", "Twin salvo", "Çift salvo"),
    ("wake-core", "Wake core", "İz çekirdeği"),
)
SMALL = (32, 48, 64, 128, 192)

DEFS = """
<defs>
  <clipPath id="icon-square"><rect width="100" height="100"/></clipPath>
  <radialGradient id="well" cx="65%" cy="36%" r="88%">
    <stop stop-color="#234a50"/><stop offset=".52" stop-color="#122832"/>
    <stop offset="1" stop-color="#0b1420"/>
  </radialGradient>
  <radialGradient id="foil" cx="72%" cy="29%" r="90%">
    <stop stop-color="#51433d"/><stop offset=".46" stop-color="#222c37"/>
    <stop offset="1" stop-color="#0b1620"/>
  </radialGradient>
  <radialGradient id="pulse" cx="70%" cy="36%" r="88%">
    <stop stop-color="#2d5250"/><stop offset=".5" stop-color="#14313b"/>
    <stop offset="1" stop-color="#0b1827"/>
  </radialGradient>
  <linearGradient id="mint" x1=".12" y1="0" x2=".84" y2="1" gradientUnits="objectBoundingBox">
    <stop stop-color="#b3ffea"/><stop offset=".42" stop-color="#5aead2"/>
    <stop offset="1" stop-color="#26988f"/>
  </linearGradient>
  <linearGradient id="fire" x1="0" y1=".9" x2="1" y2=".1" gradientUnits="objectBoundingBox">
    <stop stop-color="#e89d54"/><stop offset=".56" stop-color="#ffd077"/><stop offset="1" stop-color="#fff3bd"/>
  </linearGradient>
  <radialGradient id="field" cx="77%" cy="45%" r="78%">
    <stop stop-color="#25454b"/><stop offset=".46" stop-color="#122b35"/><stop offset=".88" stop-color="#0b1823"/><stop offset="1" stop-color="#0b1420"/>
  </radialGradient>
  <radialGradient id="aura">
    <stop stop-color="#84ebcc" stop-opacity=".22"/><stop offset=".48" stop-color="#48bcb1" stop-opacity=".10"/><stop offset="1" stop-color="#359fa4" stop-opacity="0"/>
  </radialGradient>
</defs>
"""


def svg(w, h, content, title, view=None):
    box = view or f"0 0 {w} {h}"
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" '
        f'viewBox="{box}" role="img"><title>{escape(title)}</title>{DEFS}{content}</svg>'
    )


def path(d, fill, **attrs):
    extra = "".join(f' {k.replace("_", "-")}="{v}"' for k, v in attrs.items())
    return f'<path d="{d}" fill="{fill}"{extra}/>'


def line(d, color, width, opacity=1, **attrs):
    return path(d, "none", stroke=color, stroke_width=width, opacity=opacity, **attrs)


def rect(x, y, w, h, fill):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}"/>'


def group(content, tx=0, ty=0, scale=1, transform=""):
    return (
        f'<g transform="translate({tx} {ty}) scale({scale}) {transform}">{content}</g>'
    )


def point(cx, cy, r, deg):
    a = math.radians(deg)
    return f"{cx + r * math.cos(a):.3f} {cy + r * math.sin(a):.3f}"


def arc(cx, cy, r, start, end):
    flag = int(end - start > 180)
    return f"M {point(cx, cy, r, start)} A {r} {r} 0 {flag} 1 {point(cx, cy, r, end)}"


def band(cx, cy, outer, inner, start, end, fill, bevel=0):
    flag = int(end - start > 180)
    return path(
        f"{arc(cx, cy, outer, start, end)} L {point(cx, cy, inner, end - bevel)} "
        f"A {inner} {inner} 0 {flag} 0 {point(cx, cy, inner, start + bevel)} Z",
        fill,
    )


# Custom 52-unit letterforms. Negative counters remain holes when reused in mono.
LETTERS = {
    "V": (46, "M0 0H12L23 35 35 0H47L29 52H17Z"),
    "O": (
        45,
        "M10 0H35L45 10V42L35 52H10L0 42V10ZM14 10 11 14V38L15 42H30L34 38V14L30 10Z",
    ),
    "L": (37, "M0 0H11V42H38L34 52H0Z"),
    "E": (39, "M0 0H39L35 10H11V21H32L29 30H11V42H39L35 52H0Z"),
    "Y": (45, "M0 0H13L23 19 34 0H47L29 31V52H17V31Z"),
    "W": (66, "M0 0H12L19 35 28 10H39L47 35 55 0H67L53 52H42L33 25 24 52H13Z"),
    "A": (46, "M17 0H30L48 52H35L32 42H14L10 52H-2ZM17 32H29L23 13Z"),
    "K": (46, "M0 0H11V22L31 0H45L23 25 47 52H32L13 31 11 33V52H0Z"),
    "P": (41, "M0 0H31L41 10V24L31 34H11V52H0ZM11 10V24H26L30 20V14L26 10Z"),
    "R": (
        44,
        "M0 0H31L41 10V24L33 31 45 52H32L22 34H11V52H0ZM11 10V24H26L30 20V14L26 10Z",
    ),
    "C": (43, "M10 0H40V10H15L11 14V38L15 42H43L39 52H10L0 42V10Z"),
    "I": (12, "M0 0H12V52H0Z"),
    "S": (
        39,
        "M10 0H39L35 10H15L11 14V18L15 21H29L39 31V42L29 52H0L3 42H24L28 38V34L24 31H10L0 21V10Z",
    ),
}


@lru_cache(maxsize=4)
def font(name):
    return TTFont(ROOT / "assets/fonts" / name)


def caption(
    label,
    x,
    baseline,
    size,
    color=PAPER,
    face="BarlowCondensed-Bold.ttf",
    tracking=0,
    max_width=None,
):
    """Embed outlines so browsers and stores do not have to find a local font."""
    f = font(face)
    glyphs = f.getGlyphSet()
    cmap = f.getBestCmap()
    units = f["head"].unitsPerEm
    at = 0.0
    chunks = []
    for c in label:
        key = cmap.get(ord(c))
        if not key:
            raise ValueError(f"No glyph {c!r} in {face}")
        pen = SVGPathPen(glyphs)
        glyphs[key].draw(pen)
        data = pen.getCommands()
        if data:
            chunks.append(f'<path transform="translate({at:.2f} 0)" d="{data}"/>')
        at += f["hmtx"][key][0] + tracking
    s = size / units
    if max_width:
        s = min(s, max_width / max(at, 1))
    return f'<g aria-label="{escape(label)}" fill="{color}" transform="translate({x} {baseline}) scale({s:.6f} {-s:.6f})">{"".join(chunks)}</g>'


def wordmark(title, x, y, width, color):
    letters = title.upper()
    if any(c not in LETTERS and c != " " for c in letters):
        return caption(
            letters,
            x,
            y + width * 0.11,
            width * 0.19,
            color,
            tracking=12,
            max_width=width,
        )
    at = 0
    parts = []
    for c in letters:
        if c == " ":
            at += 13
            continue
        w, d = LETTERS[c]
        parts.append(group(path(d, color, fill_rule="evenodd"), at))
        at += w + 4
    s = width / (at + 2)
    return group(group("".join(parts), 0, 0, 1, "translate(6.5 0) skewX(-7)"), x, y, s)


def symbol(kind, mode="flat", ink=None):
    """Draw each mark inside 0..100. All three have distinct outer contours."""
    if ink:
        mint = darkmint = light = gold = warm = red = coral_light = ink
    else:
        mint = "url(#mint)" if mode == "full" else TEAL
        darkmint = "#299f9b"
        light = ICE
        gold = "url(#fire)" if mode == "full" else GOLD
        warm = "#fff0bc"
        red, coral_light = CORAL, "#ffc0a4"
        if mode == "paper":
            mint, darkmint, light = "#007c76", "#155b61", "#4ab6a5"
            gold, warm, red, coral_light = "#ad5b1e", "#cd833d", "#ba514a", "#de7e65"
    if kind == "catch-shield":
        # A broken bowl with leading and trailing lips; the outlet is deliberately broad.
        base = band(50, 50, 39, 29.4, 29, 158, mint, 8) + band(
            50, 50, 39, 29.4, 166, 277, mint, 5
        )
        if not ink:
            base += band(50, 50, 39, 37.7, 172, 273, light, 0)
            base += band(50, 50, 29.5, 27.5, 41, 104, darkmint, 1)
        # The inner core and emitter share the forward bearing.
        base += path("M33 54 48 41 63 48 49 65Z", mint)
        if not ink:
            base += path("M33 54 48 41 49 54Z", light)
            base += path("M49 54 63 48 49 65 40 60Z", darkmint)
        base += path("M55 42 67 25 63 23 89 12 79 39 76 33 61 47Z", gold)
        if not ink:
            base += path("M65 28 89 12 67 25 63 23Z", warm)
        return base
    if kind == "turn-salvo":
        # Separate the two salvos with an open bend.
        base = path("M10 20 26 21 49 50 40 63 23 42 27 41Z", red)
        if not ink:
            base += path("M10 20 26 21 43 43 36 41Z", coral_light)
        base += path(
            "M29 59 40 71Q47 79 54 69L72 41 62 42 87 15 91 53 83 47 63 77Q49 98 31 79L20 67Z",
            gold,
        )
        if not ink:
            base += path(
                "M54 69 76 34 72 41 62 42 87 15 81 34 58 69Q50 84 42 77 48 79 54 69Z",
                warm,
            )
        return base
    if kind == "wake-core":
        base = band(63, 40, 41, 34.5, 105, 181, mint, 8)
        base += band(63, 40, 31.5, 26, 106, 182, mint, 6)
        base += path("M18 83 28 66 35 73Z", mint)
        # Hollow negative space between the compressed crescent wake and the leading crystal.
        base += path("M42 45 53 26 82 13 84 38 68 58 54 62Z", gold)
        if not ink:
            base += path("M42 45 53 26 82 13 63 37Z", warm)
            base += path("M63 37 82 13 84 38 68 58Z", "#ed9e58")
            base += path("M42 45 63 37 68 58 54 62Z", "#ffcb79")
            base += line("M53 26 63 37 82 13", PAPER, 1.05, 0.7)
        return base
    raise ValueError(kind)


def icon_base(kind):
    grad = {"catch-shield": "well", "turn-salvo": "foil", "wake-core": "pulse"}[kind]
    out = rect(0, 0, 100, 100, f"url(#{grad})")
    if kind == "catch-shield":
        for r in (44, 49, 58, 70):
            out += line(arc(50, 50, r, 38, 275), STEEL, 0.30, 0.55)
        out += line("M1 86 24 69 M73 29 99 9", STEEL, 0.4, 0.57)
    elif kind == "turn-salvo":
        for dx in (0, 7, 22):
            out += line(f"M{13 + dx} 100 {83 + dx} 0", STEEL, 0.45, 0.5)
        out += line("M0 45 47 100", CORAL, 0.3, 0.35)
    else:
        for r in (43, 53, 66, 80):
            out += line(arc(63, 40, r, 63, 231), STEEL, 0.4, 0.66)
        out += line("M1 91 40 59 M76 25 99 6", STEEL, 0.35, 0.55)
    return out


def icon_tile(kind):
    return (
        '<g clip-path="url(#icon-square)">'
        + icon_base(kind)
        + symbol(kind, "full")
        + "</g>"
    )


def emit_svg(p, content):
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(content + "\n", encoding="utf8")


def make_png(content, p, size=None, mode="RGBA"):
    data = resvg_py.svg_to_bytes(svg_string=content, width=size, skip_system_fonts=True)
    im = Image.open(io.BytesIO(data)).convert(mode)
    p.parent.mkdir(parents=True, exist_ok=True)
    im.save(p, optimize=True)
    return im


def pair(p, content, mode="RGBA"):
    emit_svg(p.with_suffix(".svg"), content)
    return make_png(content, p.with_suffix(".png"), mode=mode)


def lockup(title, kind, ground="ink", solid=False, mono=False):
    paper = ground == "paper"
    letters = INK if paper else PAPER
    ink = letters if mono else None
    body = rect(0, 0, 980, 230, PAPER if paper else INK) if solid else ""
    body += group(symbol(kind, "paper" if paper else "flat", ink), 19, 7, 2.12)
    body += wordmark(title, 259, 72, 684, letters)
    name = next(en for slug, en, _ in MOTIFS if slug == kind)
    return svg(980, 230, body, f"{title} · {name} · {ground}")


def icon_sheet(title):
    w, h = 1320, 670
    b = rect(0, 0, w, h, INK)
    b += wordmark(title, 51, 46, 326, PAPER)
    b += caption(
        "ICON CONCEPTS  /  İKON YÖNLERİ",
        855,
        75,
        22,
        FADE,
        "SpaceMono-Regular.ttf",
        0,
        417,
    )
    b += line("M50 108H1270", "#34505c", 1)
    for i, (slug, en, tr) in enumerate(MOTIFS):
        x = 55 + i * 421
        if i:
            b += line(f"M{x - 23} 137V620", "#34505c", 1)
        b += group(icon_tile(slug), x + 15, 145, 2.43)
        b += caption(en.upper(), x + 15, 448, 52, PAPER)
        b += caption(tr, x + 16, 480, 25, FADE, "Barlow-Regular.ttf")
        for k, size in enumerate((32, 48, 64)):
            xx = x + 15 + 88 * k
            b += group(icon_tile(slug), xx, 575 - size, size / 100)
            b += caption(f"{size} px", xx, 603, 18, FADE, "SpaceMono-Regular.ttf")
    return svg(w, h, b, f"{title} · three icon concepts at full and small sizes")


def logo_sheet(title):
    w, h = 1320, 630
    b = rect(0, 0, w, h, INK)
    b += wordmark(title, 50, 45, 326, PAPER)
    b += caption(
        "LOGO CONCEPTS  /  LOGO YÖNLERİ",
        854,
        73,
        22,
        FADE,
        "SpaceMono-Regular.ttf",
        0,
        417,
    )
    b += line("M50 107H1270", "#34505c", 1)
    for i, (slug, en, tr) in enumerate(MOTIFS):
        x = 58 + i * 422
        if i:
            b += line(f"M{x - 23} 133V585", "#34505c", 1)
        b += group(symbol(slug), x + 67, 130, 2.07)
        b += wordmark(title, x + 13, 354, 323, PAPER)
        b += rect(x + 4, 435, 355, 76, PAPER)
        b += group(symbol(slug, ink=INK), x + 12, 442, 0.62)
        b += wordmark(title, x + 85, 460, 256, INK)
        b += caption(
            en + "  /  " + tr, x + 5, 564, 25, FADE, "Barlow-Regular.ttf", 0, 350
        )
    return svg(w, h, b, f"{title} · three logo concepts with monochrome samples")


def feature(title, language):
    w, h = 1024, 500
    b = rect(0, 0, w, h, "url(#field)")
    b += '<ellipse cx="724" cy="242" rx="298" ry="239" fill="url(#aura)"/>'
    # Lightweight etched tracks give the release art depth without mimicking the HUD.
    for r in (110, 125, 166, 176, 204, 225, 255, 292, 345):
        b += line(arc(736, 251, r, 42, 284), "#538083", 0.75, 0.30)
    for a in range(0, 360, 12):
        b += line(
            "M"
            + point(736, 251, 207, a)
            + " L"
            + point(736, 251, 217 if a % 36 == 0 else 211, a),
            "#8cb5b2",
            1,
            0.49,
        )
    b += line("M-30 448C208 474 345 430 458 356S632 196 745 209", STEEL, 1, 0.6)
    b += line("M-30 462C221 466 352 431 471 353S620 209 744 217", STEEL, 0.8, 0.55)
    b += line("M404 500C487 456 524 417 566 365S635 273 668 254", TEAL, 1.1, 0.42)
    b += line("M423 500C508 449 538 412 579 358L658 264", TEAL, 0.7, 0.55)
    b += line("M834 163 990 44 M840 172 997 53 M833 188 972 80", GOLD, 1.1, 0.37)
    b += line("M-8 26 122 26 M893 470 1064 470", STEEL, 0.8, 0.45)
    # A coral attacker crosses the orbital track while the emitter fires along its own axis.
    b += group(
        path("M0 -18 18 13 5 7 0 16 -5 7 -18 13Z", CORAL)
        + path("M0 -12 5 3 0 0 -5 3Z", "#f9ccb0"),
        548,
        365,
        1.15,
        "rotate(30)",
    )
    b += line("M516 403l-24 24 M523 410l-18 19", CORAL, 2.0, 0.60)
    b += group(symbol("catch-shield", "full"), 557, 71, 3.57)
    for xx, yy, scale in ((860, 159, 1.0), (892, 128, 0.82), (919, 102, 0.62)):
        b += group(path("M-4 11 6 -13 10 -14 -1 12Z", GOLD), xx, yy, scale)
    drone = path("M0 -14 14 -3 10 9 2 5 -7 12 -15 4 -9 -3Z", "#84e6d1")
    drone += path("M-4 -3 4 -6 8 -1 0 5Z", "#e6fff2")
    b += group(drone, 870, 356, 1.12, "rotate(18)")
    b += line("M894 353l14 -4 M915 347l11 -3", TEAL, 2.5, 0.84)
    for xx, yy, color, s in (
        (639, 103, TEAL, 3),
        (963, 221, GOLD, 3),
        (565, 300, CORAL, 2),
        (863, 361, TEAL, 2),
        (920, 383, TEAL, 1.7),
        (699, 440, TEAL, 2),
        (641, 155, PAPER, 1.4),
    ):
        b += path(f"M{xx} {yy - s}l{s} {s} -{s} {s} -{s} -{s}Z", color)
    if language:
        b += wordmark(title, 72, 77, 267, PAPER)
        words = (
            ("BUILD.", "DEFEND.", "DOMINATE.")
            if language == "en"
            else ("GELİŞTİR.", "SAVUN.", "HÜKMET.")
        )
        y = (192, 275, 358)
        size = (89, 89, 89)
        for i, word in enumerate(words):
            b += caption(
                word,
                69,
                y[i],
                size[i],
                GOLD if i == len(words) - 1 else PAPER,
                max_width=423,
            )
    return svg(
        w,
        h,
        b,
        f"{title} · "
        + (
            {
                "en": "BUILD. DEFEND. DOMINATE.",
                "tr": "GELİŞTİR. SAVUN. HÜKMET.",
                None: "orbital key art",
            }[language]
        ),
    )


def native_layers(out):
    base = out / "android"
    res = base / "res"
    with Image.open(out / "catch-shield/master.png") as square:
        for density, size in (
            ("mdpi", 48),
            ("hdpi", 72),
            ("xhdpi", 96),
            ("xxhdpi", 144),
            ("xxxhdpi", 192),
        ):
            p = res / f"mipmap-{density}" / "volleywake_candidate.png"
            p.parent.mkdir(parents=True, exist_ok=True)
            square.resize((size, size), Image.Resampling.LANCZOS).save(p, optimize=True)
    bg = svg(
        432,
        432,
        icon_base("catch-shield"),
        "Adaptive full-bleed background",
        "0 0 100 100",
    )
    # The complete mark fits the central 66-dp safe circle on a 108-dp canvas.
    g = group(symbol("catch-shield", "full"), 24.5, 24.5, 0.59)
    mono = group(symbol("catch-shield", ink="#ffffff"), 24.5, 24.5, 0.59)
    for suffix, content in (
        ("foreground", svg(432, 432, g, "Adaptive foreground", "0 0 108 108")),
        ("background", bg),
        (
            "monochrome",
            svg(432, 432, mono, "Adaptive themed silhouette", "0 0 108 108"),
        ),
    ):
        emit_svg(base / f"{suffix}.svg", content)
        p = res / "drawable-nodpi" / f"volleywake_{suffix}.png"
        make_png(content, p, mode="RGB" if suffix == "background" else "RGBA")
    for v in (26, 33):
        p = res / f"mipmap-anydpi-v{v}" / "volleywake_candidate.xml"
        p.parent.mkdir(parents=True, exist_ok=True)
        mono_item = (
            '  <monochrome android:drawable="@drawable/volleywake_monochrome"/>\n'
            if v >= 33
            else ""
        )
        p.write_text(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
            '  <background android:drawable="@drawable/volleywake_background"/>\n'
            '  <foreground android:drawable="@drawable/volleywake_foreground"/>\n'
            + mono_item
            + "</adaptive-icon>\n",
            encoding="utf8",
        )


def generate(title):
    brand = MARKET / "brand"
    icons = MARKET / "icons"
    art = MARKET / "store/feature"
    licenses = brand / "licenses"
    licenses.mkdir(parents=True, exist_ok=True)
    for license_file in (ROOT / "assets/fonts").glob("*-OFL.txt"):
        shutil.copyfile(license_file, licenses / license_file.name)
    for slug, en, tr in MOTIFS:
        pair(brand / "directions" / slug, lockup(title, slug))
        data = svg(
            1024,
            1024,
            icon_base(slug) + symbol(slug, "full"),
            f"{title} · {en} / {tr}",
            "0 0 100 100",
        )
        home = icons / slug
        im = pair(home / "master", data, "RGB")
        for side in SMALL:
            im.resize((side, side), Image.Resampling.LANCZOS).save(
                home / f"preview-{side}.png", optimize=True
            )
    for name, ground, solid, mono in (
        ("master", "ink", False, False),
        ("lockup-dark", "ink", False, False),
        ("lockup-light", "paper", False, False),
        ("on-ink", "ink", True, False),
        ("on-paper", "paper", True, False),
        ("mono", "paper", False, True),
    ):
        pair(brand / name, lockup(title, "catch-shield", ground, solid, mono))
    pair(
        brand / "symbol",
        svg(240, 240, symbol("catch-shield"), f"{title} · symbol", "4 4 92 92"),
    )
    pair(
        brand / "wordmark",
        svg(800, 130, wordmark(title, 10, 15, 780, PAPER), f"{title} · wordmark"),
    )
    pair(brand / "concepts", logo_sheet(title), "RGB")
    pair(icons / "concepts", icon_sheet(title), "RGB")
    primary = Image.open(icons / "catch-shield/master.png")
    primary.resize((512, 512), Image.Resampling.LANCZOS).convert("RGBA").save(
        icons / "play-512.png", optimize=True
    )
    appicon = icons / "ios/AppIcon.appiconset"
    appicon.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(icons / "catch-shield/master.png", appicon / "AppIcon-1024.png")
    (appicon / "Contents.json").write_text(
        json.dumps(
            {
                "images": [
                    {
                        "filename": "AppIcon-1024.png",
                        "idiom": "universal",
                        "platform": "ios",
                        "size": "1024x1024",
                    }
                ],
                "info": {"author": "xcode", "version": 1},
            },
            indent=2,
        )
        + "\n",
        encoding="utf8",
    )
    native_layers(icons)
    for key in ("en", "tr", "clean"):
        pair(art / key, feature(title, None if key == "clean" else key), "RGB")


def verify():
    from xml.etree import ElementTree

    brand, icons, art = MARKET / "brand", MARKET / "icons", MARKET / "store/feature"
    for folder in (brand, icons, art):
        for f in folder.rglob("*.svg"):
            s = ElementTree.parse(f).getroot()
            if s.findall(".//{http://www.w3.org/2000/svg}text") or s.findall(
                ".//{http://www.w3.org/2000/svg}image"
            ):
                raise ValueError(f"Unexpected external font/image dependency in {f}")
        for f in folder.rglob("*.png"):
            with Image.open(f) as im:
                im.verify()
    res = icons / "android/res"
    for name in ("foreground", "monochrome"):
        with Image.open(res / "drawable-nodpi" / f"volleywake_{name}.png") as layer:
            assert layer.size == (432, 432) and layer.mode == "RGBA"
            alpha = layer.getchannel("A")
            assert alpha.getextrema() == (0, 255)
            for yy in range(layer.height):
                for xx in range(layer.width):
                    if (
                        alpha.getpixel((xx, yy))
                        and math.hypot(xx + 0.5 - 216, yy + 0.5 - 216) > 132
                    ):
                        raise ValueError(
                            f"Adaptive {name} exceeds the 66 dp safe diameter"
                        )
    for f in res.rglob("*.xml"):
        root = ElementTree.parse(f).getroot()
        assert root.tag == "adaptive-icon"
        for layer in root:
            ref = layer.attrib["{http://schemas.android.com/apk/res/android}drawable"]
            assert (
                res / "drawable-nodpi" / (ref.rsplit("/", 1)[-1] + ".png")
            ).is_file()
    for slug, *_ in MOTIFS:
        for n in (*SMALL, 1024):
            file = icons / slug / ("master.png" if n == 1024 else f"preview-{n}.png")
            with Image.open(file) as im:
                assert im.size == (n, n) and im.mode == "RGB"
    with Image.open(icons / "play-512.png") as im:
        assert (
            im.size == (512, 512)
            and im.mode == "RGBA"
            and im.getchannel("A").getextrema() == (255, 255)
        )
    assert (icons / "play-512.png").stat().st_size <= 1024 * 1024
    with Image.open(icons / "ios/AppIcon.appiconset/AppIcon-1024.png") as im:
        assert im.mode == "RGB" and im.size == (1024, 1024)
    with Image.open(brand / "master.png") as im:
        assert im.getchannel("A").getextrema() == (0, 255)
    for key in ("en", "tr", "clean"):
        with Image.open(art / f"{key}.png") as im:
            assert im.size == (1024, 500) and im.mode == "RGB"
    with Image.open(art / "en.png") as en, Image.open(art / "tr.png") as tr:
        assert ImageChops.difference(en, tr).getbbox()
    print(
        "Brand verification passed: 3 logo directions, 3 icon directions, 15 small previews, native masters, 3 feature graphics."
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--title", default="VOLLEYWAKE")
    parser.add_argument("--verify-only", action="store_true")
    args = parser.parse_args()
    if not args.verify_only:
        generate(args.title)
    verify()
