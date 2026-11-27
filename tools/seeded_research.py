"""Export a test-only Android pair whose ordinary campaign starts with the same seed."""
import argparse
import hashlib
import json
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
QA = ROOT / "build/phase-10/0.10.1/qa"
SEED = 49370


def build(source, destination, editor, env):
    with tempfile.TemporaryDirectory(prefix="volley-seed-") as scratch:
        tree = Path(scratch)
        for part in ("assets", "scenes", "resources", "scripts"):
            shutil.copytree(source / part, tree / part)
        for name in (
            "project.godot",
            "export_presets.cfg",
            "default_bus_layout.tres",
            "icon.svg",
        ):
            shutil.copyfile(source / name, tree / name)
        main = tree / "scripts/core/main.gd"
        code = main.read_text(encoding="utf8")
        initial = "var fixed_seed: int = -1"
        if code.count(initial) != 1:
            raise ValueError("Expected one unseeded launch default")
        main.write_text(
            code.replace(initial, f"var fixed_seed: int = {SEED}"), encoding="utf8"
        )
        with destination.with_suffix(".log").open("wb") as log:
            for args in (
                ["--editor", "--import"],
                ["--export-debug", "Android", destination],
            ):
                binary = (
                    Path(r"C:\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe")
                    if "--import" in args
                    else editor
                )
                subprocess.run(
                    [binary, "--headless", "--path", tree, *args],
                    env=env,
                    stdout=log,
                    stderr=subprocess.STDOUT,
                    check=True,
                    timeout=180,
                )
        if b"SCRIPT ERROR" in destination.with_suffix(".log").read_bytes():
            raise ValueError("Seeded build script error")
    return hashlib.sha256(destination.read_bytes()).hexdigest()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline", type=Path, help="Checked-out 179f116 baseline")
    args = parser.parse_args()
    sdk = ROOT / "build/phase-6/android-sdk"
    editor = ROOT / "build/phase-6/export-editor/Godot_v4.7.2-stable_win64_console.exe"
    env = dict(os.environ, ANDROID_HOME=str(sdk), ANDROID_SDK_ROOT=str(sdk))
    QA.mkdir(parents=True, exist_ok=True)
    rows = {}
    for version, source in [("0.10.0", args.baseline), ("0.10.1", ROOT)]:
        if f'config/version="{version}"' not in (source / "project.godot").read_text(
            encoding="utf8"
        ):
            raise ValueError(version)
        file = QA / f"seeded-{version}.apk"
        rows[version] = {"seed": SEED, "sha256": build(source, file, editor, env)}
    (QA / "seeded-builds.json").write_text(
        json.dumps(rows, indent=2) + "\n", encoding="utf8"
    )
