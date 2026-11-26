"""Capture an isolated, seeded game through its ordinary combat and rendering paths."""

import argparse
import json
import os
import subprocess
from pathlib import Path

from media_tools import BUILD, ROOT

SIZES = {"phone": (1080, 1920), "tablet7": (1200, 1920), "tablet10": (1600, 2560)}
RECIPES = json.loads((ROOT / "tools/marketing/shots.json").read_text(encoding="utf8"))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["movies", "stills", "scan"])
    parser.add_argument(
        "--engine",
        default=os.getenv(
            "GODOT", "C:/Dev/Godot/Godot_v4.7.2-stable_win64_console.exe"
        ),
    )
    parser.add_argument("--shot", choices=RECIPES)
    parser.add_argument(
        "--output",
        default="",
        help="Optional subdirectory under build/phase-7 for new takes",
    )
    parser.add_argument("--lang", choices=["en", "tr", "both"])
    parser.add_argument("--size", choices=SIZES)
    parser.add_argument("--fps", type=int, choices=[30, 60], default=30)
    parser.add_argument("--hide-hud", action="store_true")
    for opt in (
        "mode",
        "seed",
        "powers",
        "looks",
        "bank",
        "start",
        "still",
        "seconds",
        "until",
    ):
        parser.add_argument("--" + opt)
    arg = parser.parse_args()
    prefix = Path(arg.output)
    if prefix.is_absolute() or prefix.drive or ".." in prefix.parts:
        parser.error("Use an output folder below build/phase-7.")

    def folder_for(folder):
        return (prefix / folder).as_posix()

    languages = (
        ["en", "tr"]
        if arg.lang == "both" or (not arg.lang and arg.action == "stills")
        else [arg.lang or "en"]
    )
    flags = [
        f"--{k}={getattr(arg, k)}"
        for k in (
            "mode",
            "seed",
            "powers",
            "looks",
            "bank",
            "start",
            "still",
            "seconds",
            "until",
        )
        if getattr(arg, k) is not None
    ]
    if arg.hide_hud:
        flags.append("--hide-hud")

    def run(folder, name, driver, user):
        dest = BUILD / folder
        dest.mkdir(parents=True, exist_ok=True)
        command = [
            arg.engine,
            "--path",
            ROOT,
            "--resolution",
            "360x640",
            "--rendering-method",
            "gl_compatibility",
            *driver,
            "--log-file",
            dest / (name + ".log"),
            "--script",
            "res://tests/marketing_capture.gd",
            "--",
            *user,
            *flags,
            "--folder=" + folder,
        ]
        result = subprocess.run(
            command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=360
        )
        output = result.stdout.decode("utf8", "replace")
        (dest / (name + ".stdout")).write_text(output, encoding="utf8")
        if (
            result.returncode
            or "CAPTURE7 " not in output
            or "SCRIPT ERROR" in output
            or "ERROR:" in output
        ):
            raise RuntimeError(f"Capture failed, see {dest / (name + '.stdout')}")
        print(folder, name, flush=True)

    for lang in languages:
        base = ["--lang=" + lang, "--fps=" + str(arg.fps)]
        shot = ["--shot=" + arg.shot] if arg.shot else []
        if arg.action == "scan":
            run(folder_for("scan"), "events", ["--headless"], [*base, *shot, "--scan"])
        elif arg.action == "stills":
            for key in [arg.size] if arg.size else SIZES:
                width, height = SIZES[key]
                take_folder = "hud-free" if arg.hide_hud else "stills"
                run(
                    folder_for(f"{take_folder}/{key}/{lang}"),
                    "capture",
                    [],
                    [
                        *base,
                        *shot,
                        "--stills",
                        f"--width={width}",
                        f"--height={height}",
                    ],
                )
        else:
            folder = "camera" if lang == "en" else "camera-tr"
            if arg.hide_hud:
                folder += "-hud-free"
            folder = folder_for(folder)
            for key, spec in RECIPES.items():
                if "menu" in spec or (arg.shot and arg.shot != key):
                    continue
                run(
                    folder,
                    key,
                    [
                        "--fixed-fps",
                        str(arg.fps),
                        "--write-movie",
                        BUILD / folder / (key + ".avi"),
                    ],
                    [*base, "--shot=" + key],
                )
                info = json.loads((BUILD / folder / (key + ".json")).read_text())
                if info["image_frames"] != info["frames"] or not info["events"]:
                    raise ValueError(
                        "Missing video frames or gameplay events in " + key
                    )


if __name__ == "__main__":
    main()
