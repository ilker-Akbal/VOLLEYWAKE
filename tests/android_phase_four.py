"""Offline installation, upgrade and touch tests. Uses new, read-only AVD instances exclusively."""

import argparse
import json
import os
from pathlib import Path
import subprocess
import time
from contextlib import contextmanager

ROOT = Path(__file__).resolve().parents[1]
SDK = Path(
    os.environ.get("ANDROID_SDK_ROOT")
    or Path(os.environ["LOCALAPPDATA"]) / "Android/Sdk"
)
ADB = SDK / "platform-tools/adb.exe"
PKG = "com.gerigonder.arcade"
ACTIVITY = PKG + "/com.godot.game.GodotAppLauncher"
OUT = ROOT / "build/phase-4/qa/android-e2e"


class Probe:
    def __init__(self, serial):
        self.serial = serial

    def adb(self, *args, optional=False):
        result = subprocess.run(
            [ADB, "-s", self.serial, *map(str, args)], capture_output=True, timeout=60
        )
        if result.returncode and not optional:
            raise RuntimeError(
                (result.stderr or result.stdout).decode(errors="replace")
            )
        return result.stdout

    def sh(self, *args, optional=False):
        return (
            self.adb("shell", *args, optional=optional)
            .decode("utf-8", "replace")
            .strip()
        )

    def tap(self, x, y, delay=0.30):
        self.sh("input", "tap", x, y)
        time.sleep(delay)

    def snap(self, name):
        (OUT / (name + ".png")).write_bytes(self.adb("exec-out", "screencap", "-p"))

    def profile(self):
        blob = self.adb(
            "exec-out", "run-as", PKG, "cat", "files/profile.json", optional=True
        )
        try:
            return json.loads(blob)
        except (ValueError, UnicodeError):
            return {}

    def expect(self, predicate, description, seconds=5):
        end = time.monotonic() + seconds
        while time.monotonic() < end:
            data = self.profile()
            if predicate(data):
                return data
            time.sleep(0.15)
        self.snap("failed-" + description)
        raise AssertionError(f"{description}: profile={self.profile()}")

    def launch(self):
        response = self.sh("am", "start", "-W", "-n", ACTIVITY)
        assert "Status: ok" in response, response
        time.sleep(5)
        assert self.sh("pidof", PKG), "Game process stopped during launch"
        return response

    def install(self, phase):
        apk = ROOT / f"build/phase-{phase}/android/GeriGonder-debug.apk"
        result = self.adb("install", "-r", apk)
        assert b"Success" in result, result
        assert f"versionName=0.{phase}.0" in self.sh("dumpsys", "package", PKG)
        return self.launch()

    def finish_active(self, old_runs):
        self.sh("input", "motionevent", "DOWN", 540, 845)
        time.sleep(4.1)
        self.sh("input", "keyevent", "KEYCODE_BACK")
        self.sh("input", "motionevent", "UP", 540, 845)
        time.sleep(0.3)
        self.tap(540, 1487)
        data = self.expect(lambda p: p.get("runs", 0) > old_runs, "closed-run")
        self.tap(539, 1835)
        return data


@contextmanager
def avd(name, port):
    serial = f"emulator-{port}"
    attached = subprocess.check_output([ADB, "devices"]).decode()
    assert serial not in attached, "Use an unused emulator port"
    args = [
        SDK / "emulator/emulator.exe",
        "-avd",
        name,
        "-port",
        str(port),
        "-read-only",
        "-no-window",
        "-no-audio",
        "-no-snapshot",
        "-no-boot-anim",
        "-gpu",
        "host",
    ]
    with (OUT / f"avd-{port}.log").open("wb") as log:
        proc = subprocess.Popen(
            args,
            stdout=log,
            stderr=log,
            creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
        )
        probe = Probe(serial)
        try:
            for _ in range(100):
                if proc.poll() is not None:
                    raise RuntimeError("AVD exited during boot")
                if probe.sh(
                    "getprop", "sys.boot_completed", optional=True
                ) == "1" and probe.sh(
                    "pm", "path", "android", optional=True
                ).startswith("package:"):
                    break
                time.sleep(1)
            else:
                raise RuntimeError("AVD boot timed out")
            assert (
                probe.sh("getprop", "ro.boot.qemu") == "1"
                or probe.sh("getprop", "ro.kernel.qemu") == "1"
            )
            assert not probe.sh("pm", "path", PKG, optional=True), (
                "Use a clean AVD image; this test preserves existing installs"
            )
            probe.sh("wm", "dismiss-keyguard")
            probe.sh(
                "settings", "put", "secure", "immersive_mode_confirmations", "confirmed"
            )
            probe.sh("cmd", "connectivity", "airplane-mode", "enable")
            probe.sh("svc", "wifi", "disable")
            probe.sh("svc", "data", "disable")
            for _ in range(15):
                state = probe.sh("dumpsys", "connectivity")
                if "active default network: none" in state.lower():
                    break
                time.sleep(0.4)
            (OUT / f"offline-{port}.txt").write_text(
                "\n".join(
                    line.strip()
                    for line in state.splitlines()
                    if "active default network" in line.lower()
                ),
                encoding="utf-8",
            )
            assert probe.sh("settings", "get", "global", "airplane_mode_on") == "1"
            assert probe.sh("settings", "get", "global", "wifi_on") == "0"
            assert "active default network: none" in state.lower(), (
                "A default network remains active"
            )
            yield probe
        finally:
            if proc.poll() is None:
                probe.adb("emu", "kill", optional=True)
                try:
                    proc.wait(timeout=25)
                except subprocess.TimeoutExpired:
                    proc.terminate()


def fresh(p):
    p.install(4)
    p.snap("fresh-home")
    p.tap(954, 280)
    p.tap(812, 1083)
    data = p.expect(lambda s: s.get("version") == 2, "fresh-defaults")
    assert (
        data["crystals"] == 0
        and not data["trained"]
        and data["selected"]["equipment"] == "sentinel"
    )
    return {
        "wallet": data["crystals"],
        "owned": data["owned"],
        "profile_version": data["version"],
        "android_api": p.sh("getprop", "ro.build.version.sdk"),
        "abi": p.sh("getprop", "ro.product.cpu.abi"),
        "display": p.sh("wm", "size"),
        "offline": True,
    }


def upgrade(p):
    p.install(3)
    p.tap(520, 2140, 0.16)
    p.sh("input", "motionevent", "DOWN", 540, 845)
    time.sleep(2.15)
    p.sh("input", "motionevent", "MOVE", 822, 975)
    time.sleep(0.24)
    p.sh("input", "motionevent", "UP", 822, 975)
    p.expect(lambda s: s.get("trained") is True, "phase3-tutorial")
    p.finish_active(0)
    old = p.profile()
    assert old["version"] == 1 and old["caught"] > 0
    p.sh("am", "force-stop", PKG)
    launch = p.install(4)
    p.tap(520, 2140)
    migrated = p.expect(lambda s: s.get("version") == 2, "migrated")
    for key in (
        "best",
        "runs",
        "wins",
        "caught",
        "kills",
        "best_combo",
        "music",
        "sfx",
        "language",
        "trained",
        "shake",
        "haptics",
        "effects",
    ):
        assert migrated[key] == old[key], key
    award = p.finish_active(old["runs"])
    earned_balances = [award["crystals"]]
    assert award["crystals"] > 0
    while award["crystals"] < 12 and award["runs"] < old["runs"] + 6:
        p.tap(520, 2140)
        award = p.finish_active(award["runs"])
        earned_balances.append(award["crystals"])
    assert award["crystals"] >= 12, award["crystals"]
    p.tap(307, 1816)  # Hangar
    p.tap(432, 737)  # Core tab
    p.tap(540, 1416)  # Solar Forge
    p.snap("upgrade-hangar")
    p.tap(540, 1824)
    bought = p.expect(lambda s: "core_solar" in s.get("owned", []), "purchase")
    assert bought["crystals"] == award["crystals"] - 12
    p.tap(540, 1824)
    p.expect(lambda s: s.get("selected", {}).get("core") == "core_solar", "equipped")
    p.tap(540, 1995)
    p.tap(783, 1816)  # Game modes
    p.tap(755, 685)  # Endless
    p.tap(540, 1824)
    p.finish_active(bought["runs"])
    final = p.expect(lambda s: "endless" in s.get("records", {}), "endless-record")
    p.sh("am", "force-stop", PKG)
    p.launch()
    after = p.profile()
    for key in (
        "crystals",
        "selected",
        "owned",
        "achieved",
        "records",
        "caught",
        "runs",
    ):
        assert after[key] == final[key], key
    p.tap(307, 1816)
    p.tap(432, 737)
    p.snap("persisted-hangar")
    return {
        "legacy_best": old["best"],
        "legacy_catches": old["caught"],
        "new_schema": migrated["version"],
        "earned_balances": earned_balances,
        "before_purchase": award["crystals"],
        "cosmetic_cost": 12,
        "balance_after_relaunch": after["crystals"],
        "equipped": after["selected"],
        "mode_records": after["records"],
        "launch": launch,
        "offline": True,
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--avd", default="Pixel_8")
    parser.add_argument("--port", type=int, default=5584)
    parser.add_argument("--case", choices=["fresh", "upgrade", "both"], default="both")
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    for i, (label, run) in enumerate([("fresh", fresh), ("upgrade", upgrade)]):
        if args.case not in ("both", label):
            continue
        with avd(args.avd, args.port + 2 * i) as device:
            result = run(device)
            (OUT / (label + ".json")).write_text(
                json.dumps(result, indent=2), encoding="utf-8"
            )
            print(label, "passed", flush=True)
