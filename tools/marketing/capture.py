"""Capture VOLLEYWAKE campaign scenes through its isolated Godot QA entry point."""

import argparse
import json
import os
import re
import subprocess

from media_tools import ROOT


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--engine",
        default=os.environ.get(
            "GODOT", r"C:\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe"
        ),
    )
    args = parser.parse_args()
    log = ROOT / "build/phase-10/0.10.1/qa/capture/engine.log"
    log.parent.mkdir(parents=True, exist_ok=True)
    if not (ROOT / ".godot/global_script_class_cache.cfg").is_file():
        subprocess.run(
            [args.engine, "--headless", "--path", ROOT, "--import"], check=True
        )
    subprocess.run(
        [
            args.engine,
            "--path",
            ROOT,
            "--resolution",
            "450x800",
            "--rendering-method",
            "gl_compatibility",
            "--log-file",
            log,
            "--script",
            "res://tests/campaign_capture.gd",
        ],
        check=True,
    )
    output = log.read_text(encoding="utf-8", errors="replace")
    summary = re.search(
        r"^CAMPAIGN CAPTURE images=(\d+) clips=(\d+) frames=(\d+) failed=0$",
        output,
        re.MULTILINE,
    )
    if "SCRIPT ERROR" in output or "ERROR:" in output or not summary:
        raise RuntimeError(f"Capture logged engine errors at {log}")
    stills, clips, frame_count = map(int, summary.groups())
    index = json.loads((log.parent / "capture-index.json").read_text(encoding="utf-8"))
    if stills != len(index) or not all(
        (log.parent / item["file"]).is_file() for item in index
    ):
        raise RuntimeError(f"Incomplete screenshot index beside {log}")
    movies = [folder for folder in (log.parent / "frames").iterdir() if folder.is_dir()]
    if (
        len(movies) != clips
        or sum(len(list(folder.glob("*.jpg"))) for folder in movies) != frame_count
    ):
        raise RuntimeError(f"Incomplete gameplay frame sequences beside {log}")


if __name__ == "__main__":
    main()
