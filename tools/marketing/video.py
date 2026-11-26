"""Edit Godot's full-size viewport frames with the same take's native Movie Maker mix."""

import argparse
import json
import shutil
import subprocess
from PIL import Image, ImageDraw, ImageFont

from media_tools import ROOT, BUILD, ensure

MARKET = ROOT / "marketing"
D = ROOT / "assets/fonts/BarlowCondensed-Bold.ttf"
M = ROOT / "assets/fonts/SpaceMono-Regular.ttf"
SHOTS = json.loads((ROOT / "tools/marketing/shots.json").read_text(encoding="utf8"))
TITLES = {
    "their-ammo": (
        ("THEIR AMMO.|YOUR WEAPON.", "CATCH. AIM.|RETURN."),
        ("ONLARIN MÜHİMMATI.|SENİN SİLAHIN.", "YAKALA. NİŞAN AL.|GERİ GÖNDER."),
    ),
    "perfect-catch": (
        ("WAIT A BEAT.|THEN CATCH.", "A PERFECT|CATCH."),
        ("BİR AN BEKLE.|SONRA YAKALA.", "KUSURSUZ|YAKALAMA."),
    ),
    "perfect-return": (
        ("TIME THE|RELEASE.", "A PERFECT|RETURN."),
        ("BIRAKMA ANINI|İYİ SEÇ.", "KUSURSUZ|KARŞILIK."),
    ),
    "chain-reaction": (
        ("ONE VOLLEY.|TWO TARGETS.", "CHAIN|REACTION."),
        ("TEK SALVO.|İKİ HEDEF.", "ZİNCİRLEME|İMHA."),
    ),
    "power-combo": (
        ("FUSION. SPLIT.|ECHO.", "ONE VOLLEY.|THEN AN ECHO."),
        ("FÜZYON. BÖLÜNME.|YANKI.", "BİR SALVO.|ARDINDAN YANKI."),
    ),
    "boss-counter": (
        ("READ THE|WARDEN.", "SEND ITS|FIRE BACK."),
        ("MUHAFIZI|İZLE.", "ATEŞİNİ|GERİ GÖNDER."),
    ),
}
COLORS = ["#5be8d2", "#5be8d2", "#ffce79", "#cab3ff", "#ffce79", "#ff9585"]
TAKES = [(4, 132), (9, 111), (6, 129), (4, 132), (9, 126), (3, 180)]


def encode(cmd, target):
    target.parent.mkdir(parents=True, exist_ok=True)
    temp = target.with_name(target.stem + ".partial" + target.suffix)
    result = subprocess.run(
        [
            str(a)
            for a in [
                FF,
                "-hide_banner",
                "-loglevel",
                "error",
                "-y",
                *cmd,
                "-movflags",
                "+faststart",
                temp,
            ]
        ],
        capture_output=True,
    )
    if result.returncode:
        raise RuntimeError(result.stderr.decode("utf8", "replace"))
    temp.replace(target)
    print(target.relative_to(ROOT), flush=True)


def codec(preset="fast", crf=19):
    return [
        "-c:v",
        "libx264",
        "-preset",
        preset,
        "-crf",
        str(crf),
        "-threads",
        "4",
        "-pix_fmt",
        "yuv420p",
        "-color_primaries",
        "bt709",
        "-colorspace",
        "bt709",
        "-color_trc",
        "bt709",
        "-c:a",
        "aac",
        "-b:a",
        "160k",
        "-ar",
        "48000",
        "-ac",
        "2",
    ]


def header(lines, color, target):
    img = Image.new("RGB", (1080, 424), "#0b1722")
    draw = ImageDraw.Draw(img)
    for radius in [240, 310, 384, 510]:
        draw.arc(
            (900 - radius, -152 - radius, 900 + radius, -152 + radius),
            0,
            180,
            fill="#1d3943",
            width=2,
        )
    for line in range(3):
        draw.line(
            (885 + line * 14, 379, 1020 + line * 14, 244), fill="#355058", width=2
        )
    draw.line((80, 153, 130, 153), fill=color, width=5)
    draw.text(
        (150, 136), "VOLLEYWAKE", font=ImageFont.truetype(str(M), 27), fill="#d7e4e2"
    )
    parts = lines.split("|")
    size = 91
    while True:
        font = ImageFont.truetype(str(D), size)
        if max(draw.textlength(t, font=font) for t in parts) <= 791:
            break
        size -= 1
    for j, t in enumerate(parts):
        draw.text(
            (80, 217 + j * 91),
            t,
            font=font,
            fill="#f5f2e8" if j == 0 else color,
            anchor="lt",
        )
    draw.line((0, 423, 1080, 423), fill="#467076", width=2)
    img.save(target)


def shorts(lang, name):
    camera = BUILD / ("camera" if lang == "en" else "camera-tr")
    evidence = json.loads((camera / (name + ".json")).read_text())
    if (
        evidence["viewport"] != [1080, 1920]
        or evidence["frames"] != evidence["image_frames"]
        or not evidence["events"]
    ):
        raise ValueError("Incomplete viewport or empty event log for " + name)
    duration = float(evidence["recipe"]["seconds"])
    rate = round(evidence["frames"] / duration)
    clean = (
        MARKET / "social" / ("clean" if lang == "en" else "clean-tr") / (name + ".mp4")
    )
    encode(
        [
            "-f",
            "mjpeg",
            "-framerate",
            str(rate),
            "-i",
            camera / (name + ".mjpg"),
            "-i",
            camera / (name + ".avi"),
            "-map",
            "0:v:0",
            "-map",
            "1:a:0",
            "-t",
            str(duration),
            "-vf",
            "scale=out_color_matrix=bt709:out_range=tv,setsar=1",
            *codec(),
        ],
        clean,
    )
    area = BUILD / "overlays"
    area.mkdir(parents=True, exist_ok=True)
    overlay = []
    for i, title in enumerate(TITLES[name][0 if lang == "en" else 1]):
        path = area / f"{name}-{lang}-{i}.png"
        header(title, COLORS[list(TITLES).index(name)], path)
        overlay.append(path)
    cut = duration / 2
    # The upper and lower edges of the original HUD are cropped in this editorial cut.
    # The complete arena and all its action keep their original scale and rate.
    graph = f"[0:v]crop=1080:1480:0:320,pad=1080:1920:0:424:color=0x0b1722[game];[game][1:v]overlay=0:0[one];[one][2:v]overlay=0:0:enable='gte(t,{cut})',format=yuv420p[v]"
    encode(
        [
            "-i",
            clean,
            "-i",
            overlay[0],
            "-i",
            overlay[1],
            "-filter_complex_threads",
            "3",
            "-filter_complex",
            graph,
            "-map",
            "[v]",
            "-map",
            "0:a:0",
            "-t",
            str(duration),
            *codec(),
        ],
        MARKET / "social" / lang / (name + ".mp4"),
    )


def trailer(variant):
    inputs = []
    filters = []
    parts = []
    for i, (name, (start, frames)) in enumerate(zip(TITLES, TAKES)):
        inputs.extend(["-i", MARKET / "social" / variant / (name + ".mp4")])
        # Edit decisions are on a 30 fps timeline even if the source was recorded at 60.
        end = start + frames
        filters.extend(
            [
                f"[{i}:v]fps=30,trim=start_frame={start}:end_frame={end},setpts=PTS-STARTPTS[v{i}]",
                f"[{i}:a]atrim=start={start / 30:.8f}:end={end / 30:.8f},asetpts=PTS-STARTPTS,afade=t=in:d=0.025,afade=t=out:st={frames / 30 - 0.05:.8f}:d=0.05[a{i}]",
            ]
        )
        parts.append(f"[v{i}][a{i}]")
    filters.append("".join(parts) + "concat=n=6:v=1:a=1[v][a]")
    target = MARKET / "trailers" / variant / "gameplay-trailer.mp4"
    encode(
        [
            *inputs,
            "-filter_complex_threads",
            "3",
            "-filter_complex",
            ";".join(filters),
            "-map",
            "[v]",
            "-map",
            "[a]",
            *codec(),
        ],
        target,
    )
    if variant in ["en", "tr"]:
        media = MARKET / "website/media" / variant
        encode(
            ["-i", target, "-vf", "scale=720:1280:flags=lanczos", *codec("fast", 24)],
            media / "trailer.mp4",
        )
        # Full-screen game/clean HUD version for a future YouTube store preview.
        source = (
            MARKET
            / "trailers"
            / ("clean" if variant == "en" else "clean-tr")
            / "gameplay-trailer.mp4"
        )
        folder = MARKET / "store/google/preview"
        folder.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, folder / (variant + ".mp4"))


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument(
        "action", choices=["all", "shorts", "trailer"], default="all", nargs="?"
    )
    p.add_argument("--lang", choices=["en", "tr", "both"], default="both")
    p.add_argument("--shot", choices=TITLES)
    opt = p.parse_args()
    FF, _ = ensure()
    langs = ["en", "tr"] if opt.lang == "both" else [opt.lang]
    if opt.action in ["all", "shorts"]:
        for lang in langs:
            for item in TITLES:
                if not opt.shot or opt.shot == item:
                    shorts(lang, item)
    if opt.action in ["all", "trailer"]:
        for lang in langs:
            trailer("clean" if lang == "en" else "clean-tr")
            trailer(lang)
