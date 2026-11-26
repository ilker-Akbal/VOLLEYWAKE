"""Install signed split sets on this project's clean, separate release AVD."""

import argparse
import json
import re
import subprocess
import tempfile
import time
from pathlib import Path

import android_phase_four as device
import android_phase_six as qa

ROOT = device.ROOT
BASE = ROOT / "build/phase-6"


def install(p, variant):
    apks = BASE / f"qa/bundles/{variant}.apks"
    spec = BASE / "qa/bundles/x86_64.json"
    with tempfile.TemporaryDirectory(prefix="geri-install-") as tmp:
        bundletool = BASE / "vendor/bundletool-all-1.18.3.jar"
        subprocess.run(
            [
                "java",
                "-jar",
                str(bundletool),
                "extract-apks",
                "--apks=" + str(apks),
                "--device-spec=" + str(spec),
                "--output-dir=" + tmp,
            ],
            check=True,
            capture_output=True,
        )
        splits = list(Path(tmp).rglob("*.apk"))
        assert len(splits) >= 2 and b"Success" in p.adb(
            "install-multiple", "-r", *splits
        )
        return sorted(path.name for path in splits)


def main(serial):
    p = device.Probe(serial)
    assert p.sh("getprop", "ro.boot.qemu.avd_name") == "GeriGonder_P6_splits"
    out = BASE / "qa/release-runtime"
    out.mkdir(parents=True, exist_ok=True)
    device.OUT = out
    data = {"page_size": int(p.sh("getconf", "PAGE_SIZE"))}
    assert data["page_size"] == 16384
    p.sh("wm", "dismiss-keyguard")
    p.sh("settings", "put", "secure", "immersive_mode_confirmations", "confirmed")
    for variant in ("production", "verification"):
        pkg = device.PKG + (".verification" if variant == "verification" else "")
        qa.network(p, variant == "verification")
        splits = install(p, variant)
        activity = pkg + "/com.godot.game.GodotAppLauncher"
        p.sh("logcat", "-c")
        launch = p.sh(
            "am",
            "start",
            "-W",
            "-n",
            activity,
            "--esa",
            "command_line",
            "--,--qa-playtest,--seed=42",
        )
        assert "Status: ok" in launch
        time.sleep(6)
        buttons = qa.form(p)
        if "do not consent" in buttons:
            p.tap(*buttons["do not consent"])
        ref = qa.ReferenceInput(serial)
        ref.calibrate()
        p.snap(variant + "-home")
        ref.tap(954, 280)
        p.snap(variant + "-settings")
        p.sh("input", "keyevent", "KEYCODE_BACK")
        time.sleep(0.5)
        ref.tap(520, 2140)
        ref.sh("input", "motionevent", "DOWN", 540, 845)
        time.sleep(4.1)
        ref.sh("input", "motionevent", "MOVE", 822, 975)
        time.sleep(0.5)
        ref.sh("input", "motionevent", "UP", 822, 975)
        time.sleep(3)
        p.snap(variant + "-game")
        p.sh("input", "keyevent", "KEYCODE_HOME")
        time.sleep(1)
        p.sh("am", "start", "-n", activity)
        time.sleep(1)
        p.sh("input", "keyevent", "KEYCODE_SLEEP")
        time.sleep(1)
        p.sh("input", "keyevent", "KEYCODE_WAKEUP")
        p.sh("wm", "dismiss-keyguard")
        time.sleep(1)
        assert p.sh("pidof", pkg)
        info = p.sh("dumpsys", "package", pkg)
        flags = re.search(r"(?m)^\s*flags=\[([^\]]+)\]", info)
        assert flags and "DEBUGGABLE" not in flags[1] and "versionName=0.6.0" in info
        assert len(p.sh("pm", "path", pkg).splitlines()) >= 2
        log = p.sh(
            "logcat", "-d", "--pid", p.sh("pidof", pkg).split()[0], "-v", "brief"
        )
        assert "GERI_ADTEST " not in log and "SCRIPT ERROR" not in log
        crashes = p.sh("logcat", "-b", "crash", "-d")
        assert pkg not in crashes
        data[variant] = {
            "splits": splits,
            "package": pkg,
            "start_ms": int(re.search(r"TotalTime:\s*(\d+)", launch)[1]),
            "debuggable": False,
            "pid_after_home_sleep": True,
            "script_errors": False,
            "game_crash": False,
            "installed": True,
            "network_enabled": variant == "verification",
        }
        (out / "results.json").write_text(json.dumps(data, indent=2))
        p.sh("am", "force-stop", pkg)
        print(variant, flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--serial", default="127.0.0.1:5579")
    main(parser.parse_args().serial)
