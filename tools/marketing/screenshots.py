"""Prepare Google Play screenshots from deterministic real Godot viewports."""

import argparse
import hashlib
import io
import json
import math
from pathlib import Path

import brand
from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
MARKETING = ROOT / "marketing"
CLEAN = MARKETING / "screenshots"
STORE = MARKETING / "store/google"
TABLET_STUDIES = MARKETING / "store/tablet-concepts"
WEB = MARKETING / "website/media"
DEFAULT_STILLS = ROOT / "build/phase-7/stills"
# Each layout class has its own Godot render. No phone frame is reused for a tablet.
FORMATS = {
    "phone": ((1080, 1920), (1080, 1920)),
    "tablet7": ((1200, 1920), (1440, 2560)),
    "tablet10": ((1600, 2560), (2160, 3840)),
}
HEAD_H = 235
SHOTS = (
    (
        "perfect-catch",
        "#61ead0",
        "catch-shield",
        ("CATCH THEIR", "ATTACKS"),
        ("SALDIRILARI", "YAKALA"),
        "A turquoise shield catches incoming fire beside the core. The arena shows Perfect catch.",
        "Turkuaz kalkan çekirdeğin yanında düşman ateşini yakalıyor. Arenada kusursuz yakalama geri bildirimi görünüyor.",
    ),
    (
        "perfect-return",
        "#ffd071",
        "turn-salvo",
        ("SEND THEM", "BACK"),
        ("ATEŞİ GERİ", "GÖNDER"),
        "A returned volley leaves the core in Classic. The game registers a Perfect return.",
        "Klasik modda çekirdek yakalanan mühimmatı geri atıyor. Oyun kusursuz karşılığı kaydediyor.",
    ),
    (
        "power-combo",
        "#a3e8f2",
        "wake-core",
        ("COMBINE", "POWERS"),
        ("GÜÇLERİ", "BİRLEŞTİR"),
        "An Endless arena with Split, Fusion, Chain and Echo equipped in the loadout.",
        "Sonsuz mod arenasında Bölünme, Füzyon, Zincir ve Yankı aynı güç diziliminde.",
    ),
    (
        "boss-counter",
        "#ff8c79",
        "turn-salvo",
        ("FACE THE", "BOSSES"),
        ("BOSSLARLA", "YÜZLEŞ"),
        "The Warden fires from the top of the Boss Rush arena while the shield protects the core.",
        "Boss Serisi arenasının üstündeki Muhafız ateş ederken kalkan çekirdeği koruyor.",
    ),
    (
        "hangar",
        "#f4b775",
        "wake-core",
        ("UNLOCK YOUR", "STYLE"),
        ("GÖRÜNÜMÜNÜ", "SEÇ"),
        "The Hangar shows the Solar Forge core appearance and its crystal unlock cost.",
        "Hangarda altın çekirdek görünümünün önizlemesi ve kristalle açma bedeli görünüyor.",
    ),
    (
        "modes",
        "#b4f3df",
        "catch-shield",
        ("MASTER", "FOUR MODES"),
        ("DÖRT MODDA", "USTALAŞ"),
        "The mode chooser previews Boss Rush with the Warden and the Architect below the Classic and Endless choices.",
        "Mod seçiminde Klasik ve Sonsuz seçenekleri ile Boss Serisi önizlemesindeki Muhafız ve Mimar görünüyor.",
    ),
)


def file_hash(p):
    digest = hashlib.sha256()
    with p.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def save_png(im, dst):
    dst.parent.mkdir(parents=True, exist_ok=True)
    im.save(dst, format="PNG", compress_level=6)


def header(width, locale, shot):
    _, accent, kind, en, tr, _, _ = shot
    a, b = en if locale == "en" else tr
    canvas = brand.rect(0, 0, 1080, HEAD_H, "#101e29")
    canvas += brand.path("M557 235 935 0H1080V235Z", "#152a35")
    for r in (140, 163, 191, 229, 280):
        canvas += brand.line(brand.arc(973, 147, r, 80, 295), "#34515a", 1, 0.7)
    canvas += brand.line("M802 194 1064 28", accent, 1, 0.53)
    canvas += brand.group(brand.symbol(kind), 871, 22, 1.62)
    canvas += brand.caption(a, 47, 94, 76, brand.PAPER, max_width=747)
    canvas += brand.caption(b, 44, 196, 125, accent, max_width=760)
    # A single edge separates the message from the native UI below it.
    canvas += brand.rect(0, HEAD_H - 3, 1080, 3, "#31474e")
    canvas += brand.rect(0, HEAD_H - 3, 169, 3, accent)
    data = brand.svg(1080, HEAD_H, canvas, " ".join((a, b)))
    png = brand.resvg_py.svg_to_bytes(
        svg_string=data, width=width, skip_system_fonts=True
    )
    return Image.open(io.BytesIO(png)).convert("RGB")


def fit_box(source_size, box_size):
    """Largest centred, exact-ratio integer pixel rectangle inside the given box."""
    sw, sh = source_size
    dw, dh = box_size
    divisor = math.gcd(sw, sh)
    u, v = sw // divisor, sh // divisor
    scale = min(dw // u, dh // v)
    return u * scale, v * scale


def poster(source, output, locale, shot, *, tablet_listing=False):
    w, h = output
    if tablet_listing:
        # Large-screen Play guidance excludes extra display copy. Preserve all 5:8 UI
        # on a 9:16 canvas; the small neutral margins match the native arena surround.
        canvas = Image.new("RGB", output, (9, 20, 29))
        size = fit_box(source.size, output)
        xy = ((w - size[0]) // 2, (h - size[1]) // 2)
    else:
        canvas = Image.new("RGB", output, "#0c1821")
        band = header(w, locale, shot)
        canvas.paste(band, (0, 0))
        q = w / 1080
        y = band.height + round(12 * q)
        available = (w - 2 * round(23 * q), h - y - round(23 * q))
        size = fit_box(source.size, available)
        xy = ((w - size[0]) // 2, y + (available[1] - size[1]) // 2)
        draw = ImageDraw.Draw(canvas)
        x, y = xy
        draw.rectangle((x - 2, y - 2, x + size[0] + 1, y + size[1] + 1), fill="#38525a")
    canvas.paste(source.resize(size, Image.Resampling.LANCZOS), xy)
    return canvas, (*xy, *size)


def capture(source_dir, klass, locale, shot):
    p = source_dir / klass / locale / (shot[0] + ".png")
    with Image.open(p) as im:
        if im.size != FORMATS[klass][0]:
            raise ValueError(f"Unexpected Godot viewport {p}: {im.size}")
        if "A" in im.getbands() and im.getchannel("A").getextrema() != (255, 255):
            raise ValueError(f"Capture has uncomposited pixels: {p}")
        native = im.convert("RGB")
    data = json.loads(p.with_suffix(".json").read_text(encoding="utf-8-sig"))
    assert (
        data["capture_only"]
        and data["profile_storage"] == ""
        and data["shot"] == shot[0]
    )
    assert (
        data["hud"]
        and data["language"] == locale
        and list(native.size) == data["viewport"]
    )
    return native, data


def overview(locale):
    # The six posters are readable when the contact sheet is opened at full size.
    thumb = (324, 576)
    gap = 18
    sheet = Image.new(
        "RGB", (thumb[0] * 3 + gap * 4, thumb[1] * 2 + gap * 3), "#09131d"
    )
    for idx in range(len(SHOTS)):
        with Image.open(STORE / "phone" / locale / f"{idx + 1:02}.png") as source:
            x = gap + idx % 3 * (thumb[0] + gap)
            y = gap + idx // 3 * (thumb[1] + gap)
            sheet.paste(source.resize(thumb, Image.Resampling.LANCZOS), (x, y))
    sheet.save(
        STORE / f"{locale}-overview.jpg", quality=91, optimize=True, subsampling=0
    )


def write_alt():
    body = [
        "# Ekran görüntüsü alternatif metinleri",
        "",
        "Her sırada telefon, 7 inç ve 10 inç mağaza kareleri aynı özelliği kendi gerçek viewport’unda gösterir. Alt metinler 140 karakteri geçmez.",
        "",
        "| Sıra | English | Türkçe |",
        "| --- | --- | --- |",
    ]
    for i, (_, _, _, _, _, en, tr) in enumerate(SHOTS, 1):
        assert max(len(en), len(tr)) <= 140
        body.append(f"| {i} | {en} | {tr} |")
    (STORE / "ALT_TEXT.md").write_text("\n".join(body) + "\n", encoding="utf8")


def hud_free(raw):
    if not raw.is_dir():
        return []
    result = []
    for src in sorted(raw.rglob("*.png")):
        meta_file = src.with_suffix(".json")
        if not meta_file.is_file():
            continue
        data = json.loads(meta_file.read_text(encoding="utf-8-sig"))
        if (
            data.get("hud", True)
            or (not data.get("capture_only"))
            or data.get("profile_storage") != ""
        ):
            continue
        locale = data.get("language")
        shot = data.get("shot")
        combat = {
            "their-ammo",
            "perfect-catch",
            "perfect-return",
            "chain-reaction",
            "power-combo",
            "boss-counter",
        }
        if locale not in ("en", "tr") or shot not in combat:
            continue
        with Image.open(src) as source:
            width, height = source.size
            klass = next(
                (key for key, (size, _) in FORMATS.items() if size == (width, height)),
                None,
            )
            if not klass:
                continue
            out = CLEAN / "hud-free" / klass / locale / (shot + ".png")
            save_png(source.convert("RGB"), out)
        result.append(out.relative_to(MARKETING).as_posix())
    return result


def generate(source_dir, hud_dir):
    records = []
    for klass, (_, output_size) in FORMATS.items():
        for locale in ("en", "tr"):
            for idx, shot in enumerate(SHOTS, 1):
                native, data = capture(source_dir, klass, locale, shot)
                name = f"{idx:02}.png"
                clean = CLEAN / klass / locale / name
                save_png(native, clean)
                design, design_box = poster(native, output_size, locale, shot)
                live = STORE / klass / locale / name
                if klass == "phone":
                    release = design
                    live_box = design_box
                    web = WEB / locale / name.replace(".png", ".webp")
                    web.parent.mkdir(parents=True, exist_ok=True)
                    design.resize((648, 1152), Image.Resampling.LANCZOS).save(
                        web, format="WEBP", quality=84, method=5
                    )
                else:
                    save_png(design, TABLET_STUDIES / klass / locale / name)
                    release, live_box = poster(
                        native, output_size, locale, shot, tablet_listing=True
                    )
                save_png(release, live)
                records.append(
                    {
                        "class": klass,
                        "language": locale,
                        "file": name,
                        "shot": shot[0],
                        "source_pixels": list(native.size),
                        "output_pixels": list(output_size),
                        "listing_image_xywh": list(live_box),
                        "headline_concept_image_xywh": list(design_box),
                        "clean_sha256": file_hash(clean),
                        "store_sha256": file_hash(live),
                        "mode": data["recipe"].get("mode", data["recipe"].get("menu")),
                        "seed": data["recipe"].get("seed"),
                        "simulation_tick": data["tick"],
                        "equipped_powers": data["powers"],
                        "profile_storage": data["profile_storage"],
                    }
                )
            print(klass, locale, "six captures and compositions", flush=True)
    for locale in ("en", "tr"):
        overview(locale)
    write_alt()
    payload = {
        "baseline": "bf37443",
        "game_version": "0.6.0",
        "origin": "Godot renderer on Windows, deterministic controlled capture",
        "physical_screenshots": False,
        "max_header_fraction": HEAD_H / 1920,
        "images": records,
        "optional_hud_free": hud_free(hud_dir),
    }
    (CLEAN / "sources.json").write_text(
        json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf8"
    )


def verify(source_dir):
    manifest = json.loads((CLEAN / "sources.json").read_text(encoding="utf8"))
    assert len(manifest["images"]) == 36 and manifest["max_header_fraction"] <= 0.2
    for row in manifest["images"]:
        klass, locale, name = row["class"], row["language"], row["file"]
        paths = [CLEAN / klass / locale / name, STORE / klass / locale / name]
        assert [file_hash(p) for p in paths] == [
            row["clean_sha256"],
            row["store_sha256"],
        ]
        with Image.open(paths[0]) as native, Image.open(paths[1]) as live:
            assert (
                native.size == FORMATS[klass][0]
                and native.mode == "RGB"
                and native.format == "PNG"
            )
            assert (
                live.size == FORMATS[klass][1]
                and live.mode == "RGB"
                and live.format == "PNG"
            )
            assert (
                live.width * 16 == live.height * 9
                and paths[1].stat().st_size <= 8 * 1024 * 1024
            )
            x, y, w, h = row["listing_image_xywh"]
            assert w * native.height == h * native.width

            def matches(view, box):
                a, b, c, d = box
                return (
                    ImageChops.difference(
                        view.crop((a, b, a + c, b + d)),
                        native.resize((c, d), Image.Resampling.LANCZOS),
                    ).getbbox()
                    is None
                )

            assert matches(live, (x, y, w, h)), paths[1]
            if klass != "phone":
                with Image.open(TABLET_STUDIES / klass / locale / name) as concept:
                    assert matches(concept, row["headline_concept_image_xywh"])
            else:
                with Image.open(WEB / locale / name.replace(".png", ".webp")) as thumb:
                    assert thumb.size == (648, 1152) and thumb.format == "WEBP"
            src = source_dir / klass / locale / (row["shot"] + ".png")
            if src.is_file():
                with Image.open(src) as raw:
                    assert (
                        ImageChops.difference(native, raw.convert("RGB")).getbbox()
                        is None
                    )
    for locale in ("en", "tr"):
        with Image.open(STORE / f"{locale}-overview.jpg") as im:
            im.verify()
    for filename in manifest["optional_hud_free"]:
        with Image.open(MARKETING / filename) as im:
            assert im.mode == "RGB" and im.size in {x[0] for x in FORMATS.values()}
            im.verify()
    print(
        "Verified 36 native captures, 36 Play 9:16 listings, 24 additional tablet compositions, 12 WebP gallery previews and both overview sheets."
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--stills", type=Path, default=DEFAULT_STILLS)
    parser.add_argument(
        "--hud-free", type=Path, default=ROOT / "build/phase-7/hud-free"
    )
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--verify-only", action="store_true")
    mode.add_argument(
        "--refresh-hud-free",
        action="store_true",
        help="Add separately captured HUD-free combat stills to an existing set",
    )
    args = parser.parse_args()
    if args.refresh_hud_free:
        files = hud_free(args.hud_free)
        if not files:
            parser.error("No isolated HUD-free capture found")
        dst = CLEAN / "sources.json"
        manifest = json.loads(dst.read_text(encoding="utf8"))
        manifest["optional_hud_free"] = files
        dst.write_text(
            json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf8"
        )
    elif not args.verify_only:
        generate(args.stills, args.hud_free)
    verify(args.stills)
