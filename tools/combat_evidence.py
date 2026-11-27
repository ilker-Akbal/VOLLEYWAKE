"""Prepare compact, reproducible Phase 10 evidence from the local Godot and Android runs."""

import hashlib
import json
import wave
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build/phase-10"
QA = BUILD / "qa"
OUT = ROOT / "docs/qa/phase10"


def read(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def write(name, value):
    (OUT / name).write_text(
        json.dumps(value, indent=2, ensure_ascii=False) + "\n", encoding="utf8"
    )


def strip(name, sources, width, labels, crop=None):
    cards = []
    for source in sources:
        with Image.open(source) as picture:
            photo = picture.convert("RGB")
            if crop:
                photo = photo.crop(crop)
            photo = photo.resize(
                (width, round(photo.height * width / photo.width)),
                Image.Resampling.LANCZOS,
            )
            cards.append(photo)
    sheet = Image.new(
        "RGB", (width * len(cards), 37 + max(im.height for im in cards)), "#07131c"
    )
    draw = ImageDraw.Draw(sheet)
    for path in (
        ROOT / "assets/fonts/BarlowCondensed-SemiBold.ttf",
        Path("C:/Windows/Fonts/arial.ttf"),
    ):
        if path.exists():
            font = ImageFont.truetype(str(path), 18)
            break
    else:
        font = ImageFont.load_default()
    for i, (photo, label) in enumerate(zip(cards, labels)):
        draw.text((i * width + 12, 7), label, font=font, fill="#dbe9ed")
        sheet.paste(photo, (i * width, 37))
    sheet.save(OUT / name, quality=91, method=6)


def hashes():
    files = sorted((BUILD / "android").glob("*.apk")) + sorted(
        (BUILD / "android").glob("*.aab")
    )
    files.append(BUILD / "windows/VOLLEYWAKE.exe")
    records = {}
    for path in files:
        digest = hashlib.sha256()
        with path.open("rb") as stream:
            for part in iter(lambda: stream.read(1024 * 1024), b""):
                digest.update(part)
        records[path.relative_to(BUILD).as_posix()] = {
            "bytes": path.stat().st_size,
            "sha256": digest.hexdigest(),
        }
    return records


def content_manifest(captures, weapons):
    art = ROOT / "assets/art"
    records = {}
    for key in weapons:
        sound = ROOT / "assets/audio/combat" / (key + ".wav")
        with wave.open(str(sound), "rb") as track:
            duration = round(track.getnframes() / track.getframerate(), 4)
            waveform = hashlib.sha256(track.readframes(track.getnframes())).hexdigest()
        records[key] = {
            "pcm_sha256": waveform,
            "seconds": duration,
            "scene_png_sha256": hashlib.sha256(
                (captures / ("weapon-" + key + ".png")).read_bytes()
            ).hexdigest(),
        }
    assert len({entry["pcm_sha256"] for entry in records.values()}) == 10
    write(
        "content.json",
        {
            "weapons": records,
            "art": {
                key: hashlib.sha256((art / key).read_bytes()).hexdigest()
                for key in (
                    "ordnance.svg",
                    "station_hardware.svg",
                    "orbit_horizons.webp",
                )
            },
        },
    )


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    captures = QA / "gallery"
    for level in (1, 270):
        name = f"level-{level:03d}.png"
        strip(
            f"compare-{level:03d}.webp",
            [BUILD / "baseline" / name, captures / name],
            390,
            [f"0.9.1  /  {level:03}", f"0.10.0  /  {level:03}"],
        )
    strip(
        "directions.webp",
        [captures / f"ordnance-study-{n}.png" for n in range(3)],
        320,
        ["01  /  Core", "02  /  Etch", "03  /  Halo"],
        (65, 420, 1015, 1480),
    )
    strip(
        "quality.webp",
        [captures / "crossfire.png", captures / "crossfire-low.png"],
        350,
        ["Standard", "Low"],
        (65, 420, 1015, 1480),
    )
    strip(
        "equipment.webp",
        [captures / "modules-tr.png", captures / "evolution-en.png"],
        350,
        ["Cephanelik  /  TR", "Evolution  /  EN"],
    )
    weapons = [
        "pulse",
        "gatling",
        "railgun",
        "plasma",
        "tesla",
        "missiles",
        "beam",
        "frost",
        "scatter",
        "drone_gun",
    ]
    content_manifest(captures, weapons)
    for n in range(2):
        group = weapons[n * 5 : n * 5 + 5]
        strip(
            f"weapons-{n + 1}.webp",
            [captures / f"weapon-{item}.png" for item in group],
            238,
            [item.replace("_", " ").title() for item in group],
            (480, 650, 925, 1030),
        )
    base = BUILD / "baseline"
    write(
        "baseline.json",
        {
            "head": "90e6b14c2644ff83e3d78fbf4e7bcccd4279f4c7",
            "milestones": read(base / "stock.json"),
            "soak": read(base / "ladder-soak.json"),
            "career_wins": read(base / "campaign-routes.json")["won"],
        },
    )
    write("milestones.json", read(QA / "milestones.json"))
    route = read(QA / "campaign-routes.json")
    write(
        "career.json",
        {
            "total": route["won"],
            "total_stars": route["total_stars"],
            "first_upgrade": route["first_upgrade"],
            "gear": route["equipment_receipts"],
            "replays": route["mastery_replays"],
            "first_pass": [
                {
                    k: r[k]
                    for k in (
                        "level",
                        "attempts",
                        "active",
                        "stars",
                        "credits",
                        "health",
                        "goal",
                        "won",
                    )
                }
                for r in route["career"]
            ],
        },
    )
    write(
        "simulation.json",
        {
            "evolutions": read(QA / "evolutions.json"),
            "ladders": read(QA / "ladder-soak.json"),
            "retention": read(QA / "combat-memory.json"),
        },
    )
    directions = [
        read(QA / f)
        for f in [
            "enemy-crowd-desktop.json",
            "art-performance-1.json",
            "art-performance-2.json",
        ]
    ]
    write(
        "desktop.json",
        {"directions": directions, "matrix": read(QA / "render-matrix.json")},
    )
    packages = hashes()
    write("packages.json", packages)
    runtime = QA / "device16k-release/runtime.json"
    paired = QA / "device16k-release-pair/runtime.json"
    offline = QA / "device16k-offline-evolution/runtime.json"
    signed_out = QA / "device-play-final/runtime.json"
    if all(path.exists() for path in (runtime, paired, offline, signed_out)):
        test, pair, flight, play = map(read, (runtime, paired, offline, signed_out))
        if not all(run["completed"] for run in (test, pair, flight, play)):
            return
        expected = packages["android/VOLLEYWAKE-research-debug.apk"]["sha256"]
        assert all(
            row["sha256"] == expected
            for row in pair["crowd_comparison"]
            if row["version"] == "0.10.0"
        )
        assert test["variants"][0]["sha256"] == expected
        assert (
            play["variants"][0]["sha256"]
            == packages["android/VOLLEYWAKE-monetization-test.apk"]["sha256"]
        )
        strip(
            "offline-evolution.webp",
            [
                offline.parent / "offline-first-choice.png",
                offline.parent / "offline-evolved-volley.png",
            ],
            350,
            ["Android / Offline", "Tri-Pulse"],
        )
        strip(
            "android-input.webp",
            [
                offline.parent / "offline-cancel.png",
                offline.parent / "offline-resume.png",
            ],
            330,
            ["Android / CANCEL", "Android / Resume"],
        )
        write(
            "android.json",
            {
                "api": test["api"],
                "abi": test["abi"],
                "screen": test["screen_px"],
                "density_dpi": test["density_dpi"],
                "page_bytes": test["page_bytes"],
                "renderer": test["variants"][0]["renderer"],
                "quality": test["variants"][0]["active_costume_by_quality"],
                "touch": test["variants"][0]["touch_reticle_spokes"],
                "dense_abba": pair["crowd_comparison"],
                "offline": flight["offline_career"],
                "billing16k": test["billing_library_instrument"],
                "signed_out_4k": play["billing_library_instrument"],
                "installations": [
                    {
                        k: row[k]
                        for k in (
                            "file",
                            "sha256",
                            "package",
                            "installed_split_count",
                            "process_alive",
                            "offline_market_and_play",
                        )
                    }
                    for row in test["variants"]
                ],
            },
        )


if __name__ == "__main__":
    main()
