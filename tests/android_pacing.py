"""A/B/A on the dedicated 4 KiB AVD. Both disposable APKs use the same seed."""

import json
import re
import shutil
import subprocess
import time
import android_phase_four as device
import android_phase_six as qa
import android_phase_five as ads

ROOT = device.ROOT
BASE = ROOT / "build/phase-6"


def build():
    project = BASE / "pacing-project"
    out = BASE / "qa/pacing"
    out.mkdir(parents=True, exist_ok=True)
    project.mkdir(exist_ok=True)
    for path in ("assets", "scripts", "resources", "scenes"):
        shutil.copytree(ROOT / path, project / path, dirs_exist_ok=True)
    for path in ("project.godot", "export_presets.cfg", "default_bus_layout.tres"):
        shutil.copy2(ROOT / path, project / path)
    engine = next((BASE / "export-editor").glob("Godot*_console.exe"))

    def godot(args, log):
        result = subprocess.run(
            [engine, "--path", project, "--headless", *args],
            capture_output=True,
            timeout=160,
        )
        text = (result.stdout + result.stderr).decode("utf8", "replace")
        (out / log).write_text(
            re.sub(r"(?im)(apksigner.bat.*?sign\b).*", r"\1 [omitted]", text),
            encoding="utf8",
        )
        if result.returncode or "SCRIPT ERROR" in text or "ERROR:" in text:
            raise RuntimeError(log)

    p = project / "scripts/core/main.gd"
    source = p.read_text(encoding="utf8")
    assert source.count("seed_rng.randomize()") == 1
    source = source.replace("seed_rng.randomize()", "fixed_seed = 72")
    marker = "\tarena.detail = profile.data.effects"
    observe = '\tprint("P6_PACE ",ui.overlay.refresh_hz," ",DisplayServer.window_get_vsync_mode()," ",Engine.max_fps)\n'
    candidate = "\tif Engine.max_fps == 60 and absf(ui.overlay.refresh_hz-60)<1 and DisplayServer.window_get_vsync_mode()==DisplayServer.VSYNC_ENABLED:\n\t\tEngine.max_fps=0\n"
    assert source.count(marker) == 1
    godot(["--editor", "--import"], "import.log")
    for kind in ("cap", "vsync"):
        p.write_text(
            source.replace(
                marker, (candidate if kind == "vsync" else "") + observe + marker
            ),
            encoding="utf8",
        )
        godot(
            ["--export-debug", "Android", out / (kind + ".apk")], kind + "-export.log"
        )
    return out


def main():
    sample(build())


def sample(out):
    serial = "127.0.0.1:5577"
    subprocess.run(
        [device.ADB, "connect", serial], check=True, capture_output=True, timeout=20
    )
    p = device.Probe(serial)
    assert (
        p.sh("getprop", "ro.boot.qemu.avd_name") == "GeriGonder_P6_4k"
        and p.sh("getconf", "PAGE_SIZE") == "4096"
    )
    final_apk = BASE / "android/GeriGonder-adfree-debug.apk"
    if not final_apk.is_file():
        raise FileNotFoundError(final_apk)
    try:
        compare(p, out)
    finally:
        p.sh("am", "force-stop", device.PKG)
        assert b"Success" in p.adb("install", "-r", final_apk)


def compare(p, out):
    rows = []
    for kind in ("cap", "vsync", "cap"):
        assert b"Success" in p.adb("install", "-r", out / (kind + ".apk"))
        p.sh("logcat", "-c")
        p.launch()
        ref = qa.ReferenceInput(p.serial)
        ref.calibrate()
        ref.tap(520, 2140, 0.2)
        ref.sh("input", "motionevent", "DOWN", 540, 845)
        windows = []
        for _ in range(4):
            time.sleep(2.2)
            windows.append(ads.frames(p))
        ref.sh("input", "motionevent", "UP", 540, 845)
        monitor = [
            s.split("P6_PACE ", 1)[1].strip()
            for s in p.sh("logcat", "-d", "-s", "godot:I").splitlines()
            if "P6_PACE " in s
        ]
        rows.append(
            {
                "kind": kind,
                "seed": 72,
                "engine_mode": monitor[-1:] or None,
                "windows": windows,
            }
        )
        (out / "comparison.json").write_text(json.dumps(rows, indent=2))
        p.sh("am", "force-stop", device.PKG)
        print(
            kind,
            monitor[-1:],
            [(w["mean_fps"], w["p95_ms"]) for w in windows],
            flush=True,
        )
    assert all(r["engine_mode"] and all(r["windows"]) for r in rows)


if __name__ == "__main__":
    main()
