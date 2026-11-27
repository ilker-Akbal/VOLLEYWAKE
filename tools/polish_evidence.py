"""Assemble source-safe captures and machine-readable QA from the final local deliverables."""
import argparse
import hashlib
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build/phase-10/0.10.1"
QA = BUILD / "qa"
MEDIA = BUILD / "media"
OUT = ROOT / "docs/qa/phase10-polish"
FONT = ROOT / "assets/fonts/BarlowCondensed-Bold.ttf"


def read(p):
    return json.loads(p.read_text(encoding="utf-8-sig"))


def write(path, data):
    path.write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + "\n",
        encoding="utf8",
        newline="\n",
    )


def sums(root, paths):
    rows = {}
    for p in paths:
        with p.open("rb") as f:
            digest = hashlib.sha256()
            for block in iter(lambda: f.read(1 << 20), b""):
                digest.update(block)
        rows[p.relative_to(root).as_posix()] = {
            "bytes": p.stat().st_size,
            "sha256": digest.hexdigest(),
        }
    return rows


def layout(items, target, columns, width, height, arena=False):
    row_height = height + 35
    sheet = Image.new(
        "RGB",
        (columns * width, ((len(items) + columns - 1) // columns) * row_height),
        "#091622",
    )
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.truetype(str(FONT), 21)
    for idx, (label, path) in enumerate(items):
        with Image.open(path) as source:
            pic = source.convert("RGB")
        w, h = pic.size
        if arena:
            # The battle board sits at the center in the game's aspect-expand layout.
            s = min(w / 1080, h / 1920)
            halfw, halfh = 490 * s, 545 * s
            pic = pic.crop(
                (
                    int(w / 2 - halfw),
                    int(h / 2 - halfh),
                    int(w / 2 + halfw),
                    int(h / 2 + halfh),
                )
            )
        x, y = idx % columns * width, idx // columns * row_height
        draw.text((x + 10, y + 5), label, font=font, fill="#e4f7f0")
        pic.thumbnail((width, height), Image.Resampling.LANCZOS)
        sheet.paste(
            pic, (x + (width - pic.width) // 2, y + 35 + (height - pic.height) // 2)
        )
    sheet.save(target, quality=91, method=6)


def reproduce_art():
    from bake_enemies import BASE

    with tempfile.TemporaryDirectory(dir=QA) as scratch:
        root = Path(scratch)
        art = root / "assets/art"
        sound = root / "assets/audio/combat"
        tools = root / "tools"
        for part in (art, sound, tools):
            part.mkdir(parents=True)
        for name in ["arena_grid.png", "orbit_horizons.webp"] + [
            key + ".svg" for key in BASE
        ]:
            shutil.copyfile(ROOT / "assets/art" / name, art / name)
        for name in [
            "bake_combat.py",
            "bake_enemies.py",
            "bake_orbits.py",
            "bake_polish.py",
        ]:
            shutil.copyfile(ROOT / "tools" / name, tools / name)
        for script in ["bake_combat.py", "bake_enemies.py", "bake_polish.py"]:
            subprocess.run([sys.executable, "-B", tools / script], check=True)
        items = [
            art / name
            for name in [
                "ordnance.svg",
                "enemy_fleet.svg",
                "station_hardware.svg",
                "sky_baked.webp",
                "combat_worlds.webp",
                "combat_impacts.png",
            ]
        ]
        items += [
            sound / name
            for name in ["gatling.wav", "railgun.wav", "commander_break.wav"]
        ]
        verified = {}
        for item in items:
            source = ROOT / item.relative_to(root)
            expected = source.read_bytes()
            actual = item.read_bytes()
            if item.suffix == ".svg":
                expected = expected.replace(b"\r\n", b"\n")
                actual = actual.replace(b"\r\n", b"\n")
            if expected != actual:
                raise ValueError("Regeneration mismatch: " + item.name)
            verified[item.name] = hashlib.sha256(actual).hexdigest()
        return verified


def main(desktop_only=False):
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / ".gdignore").touch()
    before = read(QA / "stills-before/campaign-stills.json")
    after = read(QA / "stills-after/campaign-stills.json")
    if before != after or [r["level"] for r in after] != [1, 120, 270]:
        raise ValueError("Unmatched encounters")
    for row in after:
        name = f"level-{row['level']:03d}"
        layout(
            [
                ("0.10.0", QA / f"stills-before/{name}.png"),
                ("0.10.1", QA / f"stills-after/{name}.png"),
            ],
            OUT / (name + ".webp"),
            2,
            360,
            640,
        )
    boss = read(QA / "boss/boss.json")
    if (
        boss["events"][1]["bosses"] != 1
        or boss["events"][1]["panel_alpha"] > 0.05
        or boss["events"][-1]["panel_alpha"] < 0.95
        or boss["sound_playing_frames"] < 1
    ):
        raise ValueError("Commander reveal missed")
    layout(
        [
            (title, QA / "boss" / f"boss-{n}.png")
            for n, title in [
                (40, "Before contact"),
                (45, "Hull fracture"),
                (50, "Debris ring"),
                (58, "Result"),
            ]
        ],
        OUT / "commander.webp",
        4,
        225,
        400,
    )
    takes = read(MEDIA / "takes.json")
    if len(takes) != 20:
        raise ValueError("Incomplete armament film")
    clips = []
    for take in takes:
        key = take["recipe"] or take["weapon"]
        trace = read(MEDIA / (key + ".json"))
        if (
            not trace["passed"]
            or trace["activation_delta"] <= 0
            or trace["firing_frames"] <= 0
        ):
            raise ValueError(key)
        clips.append({"id": key, **trace})
    for n in range(2):
        group = []
        for ix in range(n * 5, (n + 1) * 5):
            for row in [clips[ix], clips[ix + 10]]:
                label = (
                    row["id"]
                    .replace("_", " ")
                    .title()
                    .replace("Tri Pulse", "Tri-Pulse")
                )
                group.append((label, MEDIA / (row["id"] + ".png")))
        layout(group, OUT / f"arsenal-{n+1}.webp", 2, 315, 320, True)
    paths = (
        list((BUILD / "windows").glob("*.exe"))
        + list((BUILD / "android").glob("*.apk"))
        + list((BUILD / "android").glob("*.aab"))
    )
    packages = sums(BUILD, sorted(paths))
    old = read(ROOT / "docs/qa/phase10/packages.json")
    if old != sums(BUILD.parent, [BUILD.parent / name for name in old]):
        raise ValueError("Previous deliverable changed")
    videos = sums(BUILD, sorted(MEDIA.glob("*.mp4")))
    if len(packages) != 6 or len(videos) != 22:
        raise ValueError("Incomplete distribution")
    write(
        OUT / "delivery.json",
        {
            "version": "0.10.1",
            "version_code": 12,
            "baseline": "179f116fc87f6ec81cef54937e6ed7e23055b74a",
            "packages": packages,
            "videos": videos,
            "generated_art_sha256": reproduce_art(),
        },
    )
    base = read(ROOT / "docs/qa/phase10/milestones.json")
    candidate = read(QA / "milestones.json")
    if base != candidate or len(candidate) != 141:
        raise ValueError("Combat outcomes differ")
    matrix = read(QA / "render-matrix.json")
    released = read(ROOT / "docs/qa/phase10/desktop.json")["matrix"]

    def replay_digests(source):
        return {(r["quality"], r["cap"]): r["digest"] for r in source["rows"]}

    digests = replay_digests(matrix)
    if (
        len(digests) != 9
        or len(set(digests.values())) != 1
        or digests != replay_digests(released)
    ):
        raise ValueError("Quality-dependent or changed replay")
    write(
        OUT / "replays.json",
        {
            "captures": after,
            "films": clips,
            "commander": boss,
            "milestones_identical": len(base),
            "quality_matrix": matrix,
            "memory": read(QA / "combat-memory.json"),
            "ladders": read(QA / "ladder-soak.json"),
        },
    )
    write(
        OUT / "desktop.json",
        {
            "before": read(QA / "layers-before.json"),
            "after": read(QA / "layers-after.json"),
            "crowd": read(QA / "enemy-crowd-desktop.json"),
        },
    )
    if desktop_only:
        return
    pair = read(QA / "device16k-delivery-pair/runtime.json")
    native = read(QA / "device16k-delivery-release/runtime.json")
    offline = read(QA / "device16k-delivery-offline/runtime.json")
    if not all(r["completed"] for r in [pair, native, offline]):
        raise ValueError("Device runs incomplete")
    offline_frames = QA / "device16k-delivery-offline"
    layout(
        [
            (label, offline_frames / ("offline-" + name + ".png"))
            for label, name in [
                ("Choose Tri-Pulse", "first-choice"),
                ("Hold to fire", "evolved-volley"),
                ("Cancel", "cancel"),
                ("Resume", "resume"),
            ]
        ],
        OUT / "android-offline.webp",
        4,
        225,
        400,
    )
    for r in native["variants"]:
        if (
            packages["android/" + r["file"]]["sha256"] != r["sha256"]
            or not r["process_alive"]
        ):
            raise ValueError("Installed different package")
    seeds = read(QA / "seeded-builds.json")
    arms = pair["crowd_comparison"]
    if [r["version"] for r in arms] != ["0.10.0", "0.10.1", "0.10.1", "0.10.0"]:
        raise ValueError("Pair order")
    counters = (
        "enemies",
        "minimum_roster",
        "physics_steps",
        "active_salvos",
        "births",
        "peak_bolts",
    )

    def stress_outcomes(arm):
        return [tuple(row[k] for k in counters) for row in arm["stress"]["rows"]]

    for arm in arms:
        if stress_outcomes(arm) != stress_outcomes(arms[0]):
            raise ValueError("Stress workload changed")
        hashes = old if arm["version"] == "0.10.0" else packages
        if arm["sha256"] != hashes["android/VOLLEYWAKE-research-debug.apk"]["sha256"]:
            raise ValueError("Stress build mismatch")
        if (
            arm["normal_sha256"] != seeds[arm["version"]]["sha256"]
            or arm["normal_seed"] != 49370
        ):
            raise ValueError("Unmatched normal seed")
    write(
        OUT / "android.json",
        {
            "api": native["api"],
            "abi": native["abi"],
            "display": native["screen_px"],
            "density_dpi": native["density_dpi"],
            "page_bytes": native["page_bytes"],
            "renderer": native["variants"][0]["renderer"],
            "paired_runs": arms,
            "final_native_quality": native["variants"][0]["active_costume_by_quality"],
            "final_native_crowd": native["variants"][0]["crowd_stress"],
            "installs": [
                {
                    k: v[k]
                    for k in (
                        "file",
                        "sha256",
                        "package",
                        "installed_split_count",
                        "process_alive",
                        "gles_cache_recompiles",
                    )
                }
                for v in native["variants"]
            ],
            "native_touch": native["variants"][0]["touch_reticle_spokes"],
            "offline": offline["offline_career"],
            "billing": native["billing_library_instrument"],
        },
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--desktop-only",
        action="store_true",
        help="Prepare the verified captures while the Android run is in progress",
    )
    main(parser.parse_args().desktop_only)
