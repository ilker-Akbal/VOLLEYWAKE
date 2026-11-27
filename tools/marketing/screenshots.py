"""Build and verify localized campaign store images from actual Godot renders."""

import argparse
import hashlib
import json
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
MARKET = ROOT / "marketing"
CLEAN = MARKET / "screenshots"
STORE = MARKET / "store/google"
WEB = MARKET / "website/media"
CAPTURE = ROOT / "build/phase-10/0.10.1/qa/capture"
LANGUAGES = ("en", "tr")
SIZE = (1080, 1920)
WEB_SIZE = (648, 1152)
FONT = ROOT / "assets/fonts/BarlowCondensed-Bold.ttf"
SHOTS = (
    (
        "world-01",
        "#86ebd1",
        "Command the station",
        "İstasyonu yönet",
        "The central station fights a formation in Neon Frontier.",
        "Merkez istasyon Neon Sınırı’nda bir düşman düzeniyle savaşıyor.",
    ),
    (
        "draft",
        "#ffd18a",
        "Choose your next weapon",
        "Sıradaki silahını seç",
        "A live battle pauses for a choice of three temporary upgrades.",
        "Bir çatışma üç geçici geliştirme arasından seçim yapmak için duraklatılmış.",
    ),
    (
        "arsenal",
        "#a6dbef",
        "Choose your defenses",
        "Savunmanı seç",
        "The Arsenal shows the Orbiting Shield and the Credits needed to unlock it.",
        "Cephanelikte Yörünge Kalkanı ve onu açmak için gereken Kredi görünüyor.",
    ),
    (
        "boss",
        "#ff9e87",
        "Break the boss formation",
        "Boss düzenini kır",
        "A commander and its escort face a station armed with a Pulse Cannon and a Railgun.",
        "Bir komutan ve refakatçisi, Darbe Topu ve Raylı Top kuşanmış istasyonla karşılaşıyor.",
    ),
    (
        "map-progress",
        "#c4afff",
        "Chart ten worlds",
        "On dünyayı keşfet",
        "The campaign map displays earned stars, the next level and locked encounters in Neon Frontier.",
        "Neon Sınırı kariyer haritasında kazanılan yıldızlar, sıradaki seviye ve kilitli karşılaşmalar görünüyor.",
    ),
    (
        "upgrades",
        "#f5c986",
        "Upgrade your station",
        "İstasyonunu geliştir",
        "Permanent upgrades show what earned Credits can improve.",
        "Kalıcı geliştirmelerde kazanılan Kredilerle güçlendirilebilen özellikler görünüyor.",
    ),
)


def digest(path):
    with path.open("rb") as stream:
        value = hashlib.sha256()
        for block in iter(lambda: stream.read(1 << 20), b""):
            value.update(block)
    return value.hexdigest()


def read_frame(path):
    with Image.open(path) as im:
        if im.format != "PNG" or im.size != SIZE:
            raise ValueError(f"Expected a 1080 × 1920 engine PNG at {path}")
        if "A" in im.getbands() and im.getchannel("A").getextrema() != (255, 255):
            raise ValueError(f"Uncomposited pixels in {path}")
        return im.convert("RGB")


def store_poster(frame, shot, lang):
    _, accent, en, tr, _, _ = shot
    headline = en if lang == "en" else tr
    canvas = Image.new("RGB", SIZE, "#0b1823")
    draw = ImageDraw.Draw(canvas)
    draw.rectangle((0, 0, 1079, 173), fill="#112632")
    draw.rectangle((46, 49, 54, 119), fill=accent)
    font = ImageFont.truetype(str(FONT), 83)
    while draw.textlength(headline, font=font) > 934:
        font = ImageFont.truetype(str(FONT), font.size - 1)
    draw.text((80, 85), headline, anchor="lm", font=font, fill="#eff8f4")
    draw.line((0, 174, 1080, 174), fill="#37545b", width=2)
    # 963 × 1712 is exactly 9:16. Keep every HUD pixel within the composition.
    box = (58, 191, 963, 1712)
    x, y, w, h = box
    draw.rectangle((x - 2, y - 2, x + w + 1, y + h + 1), outline="#45616a", width=2)
    canvas.paste(frame.resize((w, h), Image.Resampling.LANCZOS), (x, y))
    return canvas, box


def overview(locale):
    sheet = Image.new("RGB", (1032, 1206), "#0b1823")
    for index in range(len(SHOTS)):
        with Image.open(STORE / "phone" / locale / f"{index + 1:02}.png") as image:
            thumb = image.resize((324, 576), Image.Resampling.LANCZOS)
            sheet.paste(thumb, (15 + 339 * (index % 3), 18 + 594 * (index // 3)))
    sheet.save(STORE / f"{locale}-overview.jpg", quality=90, optimize=True)


def generate(source):
    records = []
    index = json.loads((source / "capture-index.json").read_text(encoding="utf-8-sig"))
    snapshots = {row["file"]: row for row in index}
    if len(snapshots) != len(index):
        raise ValueError("The engine capture index contains duplicate screenshots.")
    for lang in LANGUAGES:
        clean = CLEAN / "phone" / lang
        store = STORE / "phone" / lang
        web = WEB / lang
        for directory in (clean, store, web):
            directory.mkdir(exist_ok=True, parents=True)
        for index, shot in enumerate(SHOTS, 1):
            raw = source / f"{shot[0]}-{lang}.png"
            provenance = snapshots[raw.name]
            original = read_frame(raw)
            name = f"{index:02}.png"
            original.save(clean / name, compress_level=7)
            poster, box = store_poster(original, shot, lang)
            poster.save(store / name, compress_level=7)
            poster.resize(WEB_SIZE, Image.Resampling.LANCZOS).save(
                web / f"{index:02}.webp", "WEBP", quality=87, method=5
            )
            records.append(
                {
                    "language": lang,
                    "file": name,
                    "shot": shot[0],
                    "render": raw.name,
                    "seed": provenance["seed"],
                    "level": provenance["level"],
                    "active_seconds": provenance["elapsed"],
                    "page": provenance["page"],
                    "cleared_levels": provenance["cleared"],
                    "source_pixels": list(SIZE),
                    "store_frame_xywh": list(box),
                    "capture_sha256": digest(raw),
                    "clean_sha256": digest(clean / name),
                    "store_sha256": digest(store / name),
                }
            )
        overview(lang)
    manifest = {
        "version": "0.10.1",
        "source": "Godot GL Compatibility on Windows, isolated gameplay capture",
        "hardware_device_captures": False,
        "images": records,
    }
    (CLEAN / "sources.json").write_text(
        json.dumps(manifest, indent=2) + "\n", encoding="utf-8"
    )
    rows = [
        "# Google Play görselleri için alternatif metin",
        "",
        "| Sıra | English | Türkçe |",
        "| --- | --- | --- |",
    ]
    for i, shot in enumerate(SHOTS, 1):
        rows.append(f"| {i:02} | {shot[-2]} | {shot[-1]} |")
    (STORE / "ALT_TEXT.md").write_text("\n".join(rows) + "\n", encoding="utf-8")


def verify(source=None):
    manifest = json.loads((CLEAN / "sources.json").read_text(encoding="utf-8"))
    assert (
        manifest["version"] in {"0.9.1","0.10.0","0.10.1"} and manifest["hardware_device_captures"] is False
    )
    assert [(row["language"], row["shot"]) for row in manifest["images"]] == [
        (lang, shot[0]) for lang in LANGUAGES for shot in SHOTS
    ]
    for row in manifest["images"]:
        lang, name = row["language"], row["file"]
        assert row["render"] == f"{row['shot']}-{lang}.png"
        pages = {
            "draft": "choose",
            "arsenal": "arsenal",
            "map-progress": "map",
            "upgrades": "upgrades",
        }
        assert row["page"] == pages.get(row["shot"], "")
        if row["shot"] == "boss":
            assert row["level"] == 30 and row["cleared_levels"] == 29
        if row["shot"] == "map-progress":
            assert 0 < row["cleared_levels"] < 30
        if row["shot"] in ("world-01", "draft"):
            assert row["level"] == 1 and row["active_seconds"] > 0
        clean = CLEAN / "phone" / lang / name
        store = STORE / "phone" / lang / name
        assert (
            digest(clean) == row["clean_sha256"]
            and digest(store) == row["store_sha256"]
        )
        original = read_frame(clean)
        poster = read_frame(store)
        x, y, w, h = row["store_frame_xywh"]
        assert w * 16 == h * 9 and 0 <= x <= SIZE[0] - w and 0 <= y <= SIZE[1] - h
        rendered = poster.crop((x, y, x + w, y + h))
        assert (
            ImageChops.difference(
                original.resize((w, h), Image.Resampling.LANCZOS), rendered
            ).getbbox()
            is None
        )
        with Image.open(WEB / lang / (name[:2] + ".webp")) as thumb:
            assert thumb.format == "WEBP" and thumb.size == WEB_SIZE
            thumb.verify()
        if source is not None:
            raw = source / row["render"]
            assert digest(raw) == row["capture_sha256"]
            assert ImageChops.difference(original, read_frame(raw)).getbbox() is None
    return len(manifest["images"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--stills", type=Path, default=CAPTURE)
    parser.add_argument("--verify-only", action="store_true")
    args = parser.parse_args()
    if not args.verify_only:
        generate(args.stills)
    print(
        f"{verify(args.stills if args.stills.exists() else None)} localized screenshots verified"
    )
