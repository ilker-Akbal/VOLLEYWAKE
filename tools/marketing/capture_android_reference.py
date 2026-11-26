"""Capture the delivered ad-free APK on a new, read-only project test AVD."""

import hashlib
import io
import json
import os
from pathlib import Path
import socket
import subprocess
import tempfile
import time
from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[2]
STAGE = ROOT / "build/phase-7/android-reference"
OUT = ROOT / "marketing/screenshots/android-reference"
SDK = ROOT / "build/phase-6/android-sdk"
APK = ROOT / "build/phase-6/android/GeriGonder-adfree-debug.apk"
ADB = SDK / "platform-tools/adb.exe"
NAME = "GeriGonder_P7_reference"
PORT = 5592
SERIAL = f"127.0.0.1:{PORT + 1}"
PACKAGE = "com.gerigonder.arcade"
ACTIVITY = PACKAGE + "/com.godot.game.GodotAppLauncher"
EXPECTED = "3baaae710e6eb9d1bbe0c3b420f451997ead8f92662046a5932fe2d8dc7d535e"


def adb(*args, check=True):
    env = dict(os.environ, ANDROID_ADB_SERVER_PORT="5061")
    result = subprocess.run(
        [ADB, *map(str, args)], capture_output=True, check=check, env=env, timeout=60
    )
    return result.stdout


def shell(*args, check=True):
    return (
        adb("-s", SERIAL, "shell", *args, check=check)
        .decode("utf-8", "replace")
        .strip()
    )


def guard():
    if (
        shell("getprop", "ro.boot.qemu.avd_name") != NAME
        or shell("getconf", "PAGE_SIZE") != "16384"
    ):
        raise RuntimeError("Capture is limited to the private Phase 7 emulator.")


def app_screen():
    # ADB's file-sync transport includes the full PNG even for large tablet frames.
    remote = "/data/local/tmp/geri-p7-reference.png"
    local = STAGE / "latest-device-frame.png"
    shell("screencap", "-p", remote)
    adb("-s", SERIAL, "pull", remote, local)
    with Image.open(local) as frame:
        frame.verify()
    with Image.open(local) as frame:
        return frame.convert("RGB")


def teal(pixel):
    red, green, blue = pixel
    return green > 175 and green - red > 55 and blue > 135


def menu_geometry():
    for _ in range(18):
        img = app_screen()
        width, height = img.size
        rows = [
            y
            for y in range(3 * height // 4, height)
            if teal(img.getpixel((width * 2 // 3, y)))
        ]
        if len(rows) > height * 0.023:
            y = rows[0] + 5
            xs = [x for x in range(width) if teal(img.getpixel((x, y)))]
            if len(xs) > width * 0.55:
                scale = (max(xs) - min(xs) + 1) / 952
                return (min(xs) + max(xs)) / 2, (min(rows) + max(rows)) / 2, scale
        time.sleep(0.6)
    raise RuntimeError("Unable to locate the game's launch button.")


def launch():
    shell("am", "force-stop", PACKAGE)
    response = shell("am", "start", "-W", "-n", ACTIVITY)
    if "Status: ok" not in response:
        raise RuntimeError(response)
    return menu_geometry()


def tap(x, y):
    shell("input", "tap", round(x), round(y))
    time.sleep(0.55)


def motion(kind, x, y):
    shell("input", "motionevent", kind, round(x), round(y))


def capture():
    guard()
    digest = hashlib.sha256(APK.read_bytes()).hexdigest()
    if digest != EXPECTED:
        raise RuntimeError("The input APK differs from the accepted 0.6.0 build.")
    shell("wm", "dismiss-keyguard")
    shell("settings", "put", "secure", "immersive_mode_confirmations", "confirmed")
    shell("cmd", "connectivity", "airplane-mode", "enable")
    shell("svc", "wifi", "disable")
    if b"Success" not in adb("-s", SERIAL, "install", "-r", APK):
        raise RuntimeError("Private install failed.")
    installed = shell("pm", "path", PACKAGE).removeprefix("package:")
    if shell("sha256sum", installed).split()[0] != digest:
        raise RuntimeError("Installed bytes differ from the input APK.")
    OUT.mkdir(parents=True, exist_ok=True)
    if shell("pm", "clear", PACKAGE) != "Success":
        raise RuntimeError("Unable to reset the private emulator test profile.")
    rows = []
    rendered = {}

    def record(name, size, dpi, action):
        if PACKAGE not in shell("dumpsys", "window", "windows"):
            raise RuntimeError("Game window unavailable")
        frame = app_screen()
        if frame.size != size:
            raise RuntimeError(f"Unexpected Android screenshot size {frame.size}")
        path = OUT / (name + ".png")
        with io.BytesIO() as output:
            frame.save(output, format="PNG", compress_level=6)
            rendered[path.name] = output.getvalue()
        rows.append(
            {
                "file": path.name,
                "size_px": list(size),
                "density_dpi": dpi,
                "locale": "en",
                "action": action,
                "sha256": hashlib.sha256(rendered[path.name]).hexdigest(),
            }
        )
        return frame

    for kind, size, dpi in (
        ("phone", (1080, 2400), 320),
        ("tablet", (1600, 2560), 240),
    ):
        shell("am", "force-stop", PACKAGE)
        shell("wm", "size", f"{size[0]}x{size[1]}")
        shell("wm", "density", dpi)
        time.sleep(1)
        cx, play_y, scale = launch()
        menu = app_screen()
        for side, name in ((-1, "hangar"), (1, "modes")):
            tap(cx + side * 241 * scale, play_y - 316 * scale)
            frame = record(
                f"{kind}-{name}", size, dpi, f"Open {name} from the main menu."
            )
            diff = ImageChops.difference(menu.resize((32, 56)), frame.resize((32, 56)))
            if sum(max(px) > 20 for px in diff.getdata()) < 275:
                raise RuntimeError(f"{name} view did not open")
            cx, play_y, scale = launch()
        tap(cx, play_y)
        if kind == "phone":
            center_y = play_y - 872 * scale
            motion("DOWN", cx, center_y - 423 * scale)
            time.sleep(4.2)
            record(
                "phone-catch",
                size,
                dpi,
                "Hold the shield toward the tutorial drone to store incoming energy.",
            )
            motion("MOVE", cx + 282 * scale, center_y - 293 * scale)
            time.sleep(0.5)
            motion("UP", cx + 282 * scale, center_y - 293 * scale)
            time.sleep(2)
            profile = json.loads(shell("run-as", PACKAGE, "cat", "files/profile.json"))
            if not profile["trained"] or profile["language"] != "en":
                raise RuntimeError(
                    "The ordinary tutorial was not completed in English."
                )
        time.sleep(8)
        record(
            f"{kind}-classic",
            size,
            dpi,
            "Enter a normal Classic run through the menu and capture its opening wave.",
        )
    guard()
    evidence = {
        "package": PACKAGE,
        "version": "0.6.0",
        "apk_sha256": digest,
        "installed_apk_sha256_matched": True,
        "android_api": int(shell("getprop", "ro.build.version.sdk")),
        "abi": shell("getprop", "ro.product.cpu.abi"),
        "page_bytes": int(shell("getconf", "PAGE_SIZE")),
        "runtime": "Android Emulator, private API 36 Google APIs image, read-only",
        "method": "ADB touchscreen input, native screencap -p, adb pull, RGB PNG without cropping or overlays",
        "profiles": "ephemeral emulator, no personal data, fresh random run seeds",
        "captures": rows,
    }
    rendered["provenance.json"] = (json.dumps(evidence, indent=2) + "\n").encode(
        "utf-8"
    )
    for name, data in rendered.items():
        candidate = STAGE / (name + ".pending")
        candidate.write_bytes(data)
        candidate.replace(OUT / name)
    print(f"{len(rows)} Android reference captures, installed SHA-256 verified")


def main():
    STAGE.mkdir(parents=True, exist_ok=True)
    source = ROOT / "build/phase-6/avds/GeriGonder_P6_16k.avd/config.ini"
    for port in (PORT, PORT + 1):
        with socket.socket() as test:
            test.bind(("127.0.0.1", port))
    with tempfile.TemporaryDirectory(dir=STAGE, prefix="avds-") as private:
        avd_home = Path(private).resolve()
        if avd_home.parent != STAGE.resolve():
            raise RuntimeError("Unexpected temporary location")
        avd = avd_home / (NAME + ".avd")
        avd.mkdir()
        config = source.read_text(encoding="ascii").replace("GeriGonder_P6_16k", NAME)
        (avd / "config.ini").write_text(config, encoding="ascii")
        (avd_home / (NAME + ".ini")).write_text(
            f"avd.ini.encoding=UTF-8\npath={avd}\ntarget=android-36\n", encoding="ascii"
        )
        env = dict(
            os.environ,
            ANDROID_HOME=str(SDK),
            ANDROID_SDK_ROOT=str(SDK),
            ANDROID_AVD_HOME=str(avd_home),
            ANDROID_ADB_SERVER_PORT="5061",
        )
        adb("start-server")
        command = [
            SDK / "emulator/emulator.exe",
            "-avd",
            NAME,
            "-port",
            str(PORT),
            "-read-only",
            "-no-window",
            "-no-snapshot",
            "-no-audio",
            "-no-boot-anim",
            "-gpu",
            "host",
        ]
        with (STAGE / "reference-emulator.log").open("wb") as log:
            proc = subprocess.Popen(
                command,
                env=env,
                stdout=log,
                stderr=subprocess.STDOUT,
                creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
            )
            try:
                for _ in range(100):
                    if proc.poll() is not None:
                        raise RuntimeError("Private emulator exited while booting")
                    adb("connect", SERIAL, check=False)
                    if shell("getprop", "sys.boot_completed", check=False) == "1":
                        break
                    time.sleep(2)
                else:
                    raise RuntimeError("Private emulator did not boot")
                capture()
            finally:
                if shell("getprop", "ro.boot.qemu.avd_name", check=False) == NAME:
                    shell("reboot", "-p", check=False)
                try:
                    proc.wait(timeout=25)
                except subprocess.TimeoutExpired:
                    proc.terminate()
                    proc.wait(timeout=15)


if __name__ == "__main__":
    main()
