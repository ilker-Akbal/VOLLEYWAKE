"""Run one rendered QA script and sample its Godot process at 500 ms intervals."""

import argparse
import json
import os
import subprocess
import threading
from pathlib import Path
import psutil


def measure(engine, project, script, output, fps):
    command = [
        str(engine),
        "--path",
        str(project),
        "--resolution",
        "450x800",
        "--rendering-method",
        "gl_compatibility",
        "--max-fps",
        str(fps),
        "--script",
        "res://tests/" + script + ".gd",
    ]
    output.parent.mkdir(parents=True, exist_ok=True)
    with subprocess.Popen(
        command,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        encoding="utf8",
        errors="replace",
        creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
    ) as child:
        proc = psutil.Process(child.pid)
        stage = ["startup"]
        samples = {}
        stop = threading.Event()

        def sample():
            target = proc
            target.cpu_percent()
            while not stop.wait(0.5):
                try:
                    # The console launcher on Windows starts the actual renderer as its child.
                    if target == proc and "_console" in proc.name().lower():
                        children = [
                            c
                            for c in proc.children()
                            if c.name().lower().startswith("godot")
                            and "_console" not in c.name().lower()
                        ]
                        if not children:
                            continue
                        target = children[0]
                        target.cpu_percent()
                        continue
                    samples.setdefault(stage[0], []).append(
                        [target.memory_info().rss, target.cpu_percent()]
                    )
                except psutil.NoSuchProcess:
                    return

        thread = threading.Thread(target=sample)
        thread.start()
        with output.with_suffix(".log").open("w", encoding="utf8") as log:
            errors = []
            for line in child.stdout:
                log.write(line)
                if line.startswith("PROFILE_STAGE "):
                    stage[0] = line.split(maxsplit=1)[1].strip()
                if "SCRIPT ERROR" in line or line.startswith("ERROR:"):
                    errors.append(line)
        child.wait()
        stop.set()
        thread.join()
    output.write_text(
        json.dumps(
            {
                "interval_s": 0.5,
                "columns": ["working_set_bytes", "cpu_percent_one_core"],
                "stages": samples,
            },
            indent=1,
        )
    )
    if max((v[0] for rows in samples.values() for v in rows), default=0) < 32 * 1024**2:
        raise RuntimeError("Godot renderer working set was not sampled")
    if child.returncode or errors:
        raise SystemExit(f"QA errors in {output.with_suffix('.log')}: {errors[:2]}")


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("project", type=Path)
    p.add_argument(
        "script",
        choices=["benchmark", "phase_four_visual", "render_endurance", "fixed_load"],
    )
    p.add_argument("output", type=Path)
    p.add_argument(
        "--engine",
        type=Path,
        default=Path(
            os.getenv("GODOT_BIN", "C:/Dev/Godot/Godot_v4.7.2-stable_win64_console.exe")
        ),
    )
    p.add_argument("--fps", type=int, default=120)
    a = p.parse_args()
    measure(a.engine, a.project, a.script, a.output, a.fps)
