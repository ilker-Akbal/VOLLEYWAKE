"""Record verified combat runs with Godot Movie Maker and ship portable H.264/AAC copies."""
import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/marketing"))
from media_tools import ensure

DEST = ROOT / "build/release/1.0.0-build14/media"
QA = DEST.parent / "qa"
FPS = 30
TITLES = {
    "pulse": "Pulse Cannon",
    "gatling": "Gatling Cannon",
    "railgun": "Railgun",
    "missiles": "Homing Missiles",
    "tesla": "Tesla Arc",
    "plasma": "Plasma Launcher",
    "frost": "Frost Cannon",
    "scatter": "Scatter Cannon",
    "beam": "Beam Laser",
    "drone_gun": "Combat Drone",
    "tri_pulse": "Tri-Pulse",
    "vulcan_storm": "Vulcan Storm",
    "hyper_rail": "Hyper Rail",
    "hellstorm": "Hellstorm",
    "thunder_vortex": "Thunder Vortex",
    "cluster_nova": "Cluster Nova",
    "absolute_zero": "Absolute Zero",
    "shrapnel_storm": "Shrapnel Storm",
    "solar_lance": "Solar Lance",
    "armada": "Armada",
}


def invoke(args, log=None, env=None, timeout=120):
    result = subprocess.run(
        list(map(str, args)), cwd=ROOT, env=env, capture_output=True, timeout=timeout
    )
    if log:
        log.write_bytes(result.stdout + result.stderr)
    if result.returncode:
        raise RuntimeError(
            (result.stdout + result.stderr).decode(errors="replace")[-1000:]
        )
    return result.stdout


def stream_info(probe, path):
    return json.loads(
        invoke([probe, "-v", "error", "-show_streams", "-of", "json", path])
    )["streams"]


def movie_project(folder, engine):
    # Movie Maker reads the project's window override before the SceneTree starts.
    # Import an isolated source copy at recording resolution, leaving the desktop launch size intact.
    project = folder / "project"
    project.mkdir()
    for part in ("assets", "resources", "scenes", "scripts", "tests"):
        shutil.copytree(
            ROOT / part, project / part, ignore=shutil.ignore_patterns("__pycache__")
        )
    for name in ("icon.svg", "default_bus_layout.tres", "project.godot"):
        shutil.copyfile(ROOT / name, project / name)
    settings = project / "project.godot"
    data = settings.read_text(encoding="utf8")
    data = data.replace(
        "window_width_override=450", "window_width_override=720"
    ).replace("window_height_override=800", "window_height_override=1280")
    settings.write_text(data, encoding="utf8")
    invoke(
        [engine, "--path", project, "--headless", "--editor", "--import"],
        QA / "movie-import.log",
    )
    return project


def caption(key, take, folder):
    image = Image.new("RGB", (720, 72), "#0b1925")
    pen = ImageDraw.Draw(image)
    large = ImageFont.truetype(str(ROOT / "assets/fonts/BarlowCondensed-Bold.ttf"), 40)
    small = ImageFont.truetype(str(ROOT / "assets/fonts/BarlowCondensed-Bold.ttf"), 25)
    pen.text((16, 7), TITLES[key], font=large, fill="#f1f5f2")
    subtitle = TITLES[take["weapon"]] if take["recipe"] else "VOLLEYWAKE"
    pen.text((700, 36), subtitle, font=small, fill="#84e9d3", anchor="rm")
    image.save(folder / "caption.png")


def film(engine, project, ffmpeg, probe, take, folder):
    key = take["recipe"] or take["weapon"]
    env = dict(os.environ, VOLLEY_REEL_OUT=str(DEST), VOLLEY_TAKE=key)
    movie = folder / "source.avi"
    invoke(
        [
            engine,
            "--path",
            project,
            "--resolution",
            "720x1280",
            "--write-movie",
            movie,
            "--fixed-fps",
            str(FPS),
            "--script",
            "res://tests/combat_reel.gd",
        ],
        QA / (key + "-movie.log"),
        env,
    )
    trace = json.loads((DEST / (key + ".json")).read_text())
    if (
        not trace["passed"]
        or trace["activation_delta"] < 1
        or trace["firing_frames"] < 20
    ):
        raise ValueError(key)
    start = trace["movie_start"]
    length = trace["frames"]
    original = stream_info(probe, movie)
    video = next(s for s in original if s["codec_type"] == "video")
    if (video["width"], video["height"]) != (720, 1280):
        raise ValueError(video)
    if int(video["nb_frames"]) < start + length:
        raise ValueError((key, start, length, video["nb_frames"]))
    caption(key, take, folder)
    dest = DEST / (key + ".mp4")
    graph = (
        f"[0:v]trim=start_frame={start}:end_frame={start+length},setpts=PTS-STARTPTS,pad=720:1352:0:72:black[v];"
        "[v][1:v]overlay=0:0,format=yuv420p[out];"
        f"[0:a]atrim=start={start/FPS}:end={(start+length)/FPS},asetpts=PTS-STARTPTS[a]"
    )
    invoke(
        [
            ffmpeg,
            "-hide_banner",
            "-loglevel",
            "error",
            "-y",
            "-i",
            movie,
            "-i",
            folder / "caption.png",
            "-filter_complex",
            graph,
            "-map",
            "[out]",
            "-map",
            "[a]",
            "-frames:v",
            length,
            "-c:v",
            "libx264",
            "-preset",
            "fast",
            "-crf",
            "19",
            "-c:a",
            "aac",
            "-b:a",
            "144k",
            "-movflags",
            "+faststart",
            dest,
        ]
    )
    streams = stream_info(probe, dest)
    if [(s["codec_name"], s["codec_type"]) for s in streams] != [
        ("h264", "video"),
        ("aac", "audio"),
    ]:
        raise ValueError(key)
    if int(streams[0]["nb_frames"]) != length or float(streams[1]["duration"]) < 4.9:
        raise ValueError(key)
    invoke([ffmpeg, "-v", "error", "-xerror", "-i", dest, "-f", "null", "-"])
    print(key, trace["main_salvos"], trace["activation_delta"], flush=True)


def compile_takes(ffmpeg, probe, folder, name, members):
    paths = [DEST / (key + ".mp4") for key in members]
    manifest = folder / "inputs.txt"
    manifest.write_text(
        "".join(f"file '{path.as_posix()}'\n" for path in paths), encoding="utf8"
    )
    # Keep the encoded pictures intact. Each AAC take has encoder priming, so
    # join the decoded five-second tracks before encoding a continuous soundtrack.
    audio_inputs = []
    filters = []
    for i, path in enumerate(paths, start=1):
        audio_inputs.extend(["-i", path])
        filters.append(f"[{i}:a]atrim=duration=5,asetpts=PTS-STARTPTS[a{i}]")
    labels = "".join(f"[a{i}]" for i in range(1, len(paths) + 1))
    filters.append(f"{labels}concat=n={len(paths)}:v=0:a=1[audio]")
    output = folder / (name + ".mp4")
    invoke(
        [
            ffmpeg,
            "-v",
            "error",
            "-y",
            "-f",
            "concat",
            "-safe",
            "0",
            "-i",
            manifest,
            *audio_inputs,
            "-filter_complex",
            ";".join(filters),
            "-map",
            "0:v:0",
            "-map",
            "[audio]",
            "-c:v",
            "copy",
            "-c:a",
            "aac",
            "-b:a",
            "144k",
            "-movflags",
            "+faststart",
            output,
        ]
    )
    streams = stream_info(probe, output)
    if (
        int(streams[0]["nb_frames"]) != len(paths) * 150
        or abs(float(streams[1]["duration"]) - len(paths) * 5) > 0.01
    ):
        raise ValueError(name)
    invoke([ffmpeg, "-v", "error", "-xerror", "-i", output, "-f", "null", "-"])
    output.replace(DEST / (name + ".mp4"))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--engine",
        type=Path,
        default=Path(r"C:\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe"),
    )
    parser.add_argument("--only", choices=tuple(TITLES))
    parser.add_argument(
        "--resume",
        action="store_true",
        help="Reuse previously verified takes in this build.",
    )
    args = parser.parse_args()
    DEST.mkdir(parents=True, exist_ok=True)
    QA.mkdir(parents=True, exist_ok=True)
    ffmpeg, probe = ensure()
    env = dict(os.environ, VOLLEY_REEL_OUT=str(DEST))
    invoke(
        [
            args.engine,
            "--path",
            ROOT,
            "--headless",
            "--script",
            "res://tests/combat_reel.gd",
            "--",
            "--plan",
        ],
        QA / "reel-plan.log",
        env,
        360,
    )
    takes = json.loads((DEST / "takes.json").read_text())
    if len(takes) != 20:
        raise ValueError("Expected ten weapons and ten evolution witnesses")
    with tempfile.TemporaryDirectory(dir=QA) as scratch:
        folder = Path(scratch)
        project = movie_project(folder, args.engine)
        for take in takes:
            key = take["recipe"] or take["weapon"]
            if args.only and key != args.only:
                continue
            if (
                args.resume
                and (DEST / (key + ".mp4")).is_file()
                and (DEST / (key + ".json")).is_file()
            ):
                trace = json.loads((DEST / (key + ".json")).read_text())
                if (
                    trace.get("passed")
                    and trace.get("take") == take
                    and len(stream_info(probe, DEST / (key + ".mp4"))) == 2
                ):
                    continue
            film(args.engine, project, ffmpeg, probe, take, folder)
        if args.only:
            return
        for evolved, name in [(False, "weapons"), (True, "evolutions")]:
            members = [
                take["recipe"] or take["weapon"]
                for take in takes
                if bool(take["recipe"]) == evolved
            ]
            compile_takes(ffmpeg, probe, folder, name, members)


if __name__ == "__main__":
    main()
