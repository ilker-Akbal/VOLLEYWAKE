"""Launch final artifacts on a fresh 16 KiB API 36 emulator and collect actual market screens."""

import argparse
import hashlib
import io
import json
import math
import os
import re
import socket
import subprocess
import tempfile
import time
from pathlib import Path

from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build/release/1.0.0"
PACKAGE = "com.gerigonder.arcade"
WIDTH, HEIGHT = 720, 1280
DENSITY = 280


def exercise(
    sdk,
    *,
    probe=None,
    bundle_splits=False,
    play_store=False,
    profiles=False,
    profiles_only=False,
    run_label="",
    baseline_apk=None,
    compare_crowds=None,
    seeded_normal=False,
    offline_profile=None,
    languages=False,
):
    OUT = BUILD / ("qa/device-play" if play_store else "qa/device16k")
    NAME = "VolleyWake_8A_private_play" if play_store else "VolleyWake_8A_private_16k"
    PORT = 5596 if play_store else 5594
    ADB_PORT = 5066 if play_store else 5065
    SERIAL = f"127.0.0.1:{PORT + 1}"
    if profiles_only:
        OUT = BUILD / "qa/device16k-profiles"
        NAME, PORT, ADB_PORT = "VolleyWake_8A_private_profiles", 5600, 5068
        SERIAL = f"127.0.0.1:{PORT + 1}"
        profiles = True
    if baseline_apk and (not profiles or play_store):
        raise ValueError("Use the paired baseline on the private research performance device")
    if compare_crowds and not run_label:
        run_label = "crowd-comparison"
    if run_label:
        if not re.fullmatch(r"[A-Za-z0-9_-]{1,40}", run_label):
            raise ValueError("Use a short local evidence label")
        OUT = OUT.with_name(OUT.name + "-" + run_label)
    page_size = "4096" if play_store else "16384"
    OUT.mkdir(parents=True, exist_ok=True)
    env = dict(
        os.environ,
        ANDROID_ADB_SERVER_PORT=str(ADB_PORT),
        ANDROID_HOME=str(sdk),
        ANDROID_SDK_ROOT=str(sdk),
    )

    def adb(*args, check=True):
        result = subprocess.run(
            [sdk / "platform-tools/adb.exe", *map(str, args)],
            env=env,
            capture_output=True,
            timeout=75,
            check=False,
        )
        if check and result.returncode:
            diagnostic = (result.stdout + result.stderr).decode("utf8", "replace")
            raise RuntimeError("Private emulator command failed: " + diagnostic[-650:])
        return result.stdout

    def shell(*args, check=True):
        return (
            adb("-s", SERIAL, "shell", *args, check=check)
            .decode("utf8", "replace")
            .strip()
        )

    def guard():
        if (
            shell("getprop", "ro.boot.qemu.avd_name") != NAME
            or shell("getconf", "PAGE_SIZE") != page_size
        ):
            raise RuntimeError("Unexpected emulator or memory page size")

    def frame():
        last = None
        for _ in range(4):
            try:
                data = adb("-s", SERIAL, "exec-out", "screencap", "-p")
                with Image.open(io.BytesIO(data)) as source:
                    if source.size != (WIDTH, HEIGHT):
                        raise RuntimeError(
                            f"Unexpected Android dimensions {source.size}"
                        )
                    return source.convert("RGB")
            except (OSError, RuntimeError) as failure:
                last = failure
                adb("connect", SERIAL, check=False)
                time.sleep(0.5)
        raise RuntimeError("Unable to read private Android display") from last

    def teal(color):
        r, g, b = color
        return g > 175 and g - r > 55 and b > 135

    def menu():
        for _ in range(35):
            current = frame()
            # The filled world-progress strip sits above BATTLE on earned profiles.
            # Require one contiguous button-height band before measuring its width.
            start = None
            for y in range(HEIGHT // 2, HEIGHT * 4 // 5):
                if teal(current.getpixel((WIDTH * 2 // 3, y))):
                    if start is None:
                        start = y
                    continue
                if start is not None and y - start > HEIGHT * 0.023:
                    xs = [x for x in range(WIDTH) if teal(current.getpixel((x, start + 5)))]
                    if len(xs) > WIDTH * 0.55:
                        return current, (max(xs) + min(xs)) / 2, (y + start) / 2, (max(xs)-min(xs)+1)/952
                start = None
            time.sleep(0.5)
        raise RuntimeError("Game launch button was not visible")

    def tap(x, y):
        shell("input", "tap", round(x), round(y))
        time.sleep(1.0)

    def changed(before, after):
        diff = ImageChops.difference(before.resize((36, 64)), after.resize((36, 64)))
        return sum(max(rgb) > 24 for rgb in diff.getdata()) > 145

    def touch_reticle():
        # The arena draws a 13-design-unit teal ring at the owned contact. Count its
        # circumference on the real 720px-wide surface independently of the HUD text.
        right, lower = (542, 650), (348, 823)

        def sample(label):
            screen = frame()
            (OUT / ("control-" + label + ".png")).write_bytes(png(screen))
            counts = []
            for x, y in (right, lower):
                hits = 0
                for i in range(32):
                    angle = math.tau * i / 32
                    hits += any(
                        teal(screen.getpixel((round(x+r*math.cos(angle)),round(y+r*math.sin(angle)))))
                        for r in (7, 8, 9, 10)
                    )
                counts.append(hits)
            return counts

        idle = sample("idle")
        try:
            shell("input", "motionevent", "DOWN", *right)
            time.sleep(0.35)
            held = sample("pressed")
            shell("input", "motionevent", "MOVE", *lower)
            time.sleep(0.35)
            dragged = sample("dragged")
        finally:
            shell("input", "motionevent", "UP", *lower)
        time.sleep(0.3)
        lifted = sample("released")
        rows = {"idle":idle, "held":held, "dragged":dragged, "released":lifted}
        if not (held[0] >= 22 and dragged[1] >= 22 and held[0]-idle[0] >= 14
                and held[0]-dragged[0] >= 14 and dragged[1]-lifted[1] >= 14):
            raise RuntimeError("Native touch did not move and release the visible reticle: " + str(rows))
        return rows

    def install_research(apk, version):
        guard()
        apk = apk.resolve(strict=True)
        digest = hashlib.sha256(apk.read_bytes()).hexdigest()
        if shell("pm", "path", PACKAGE, check=False).startswith("package:"):
            if b"Success" not in adb("-s", SERIAL, "uninstall", PACKAGE):
                raise RuntimeError("Could not replace the private research installation")
        if b"Success" not in adb("-s", SERIAL, "install", apk):
            raise RuntimeError("Could not install the comparison APK")
        installed = shell("dumpsys", "package", PACKAGE)
        if f"versionName={version}" not in installed:
            raise RuntimeError("Unexpected comparison package version")
        origin = shell("pm", "path", PACKAGE).splitlines()[0].removeprefix("package:")
        if shell("sha256sum", origin).split()[0] != digest:
            raise RuntimeError("Installed comparison bytes differ from the supplied APK")
        return digest

    def crowd_sample(package):
        shell("am", "force-stop", package)
        shell("run-as", package, "rm", "-f", "files/crowd-qa.json")
        shell("run-as", package, "touch", "files/crowd-qa.request")
        shell("am", "start", "-W", "-n", package + "/com.godot.game.GodotAppLauncher")
        for _ in range(90):
            raw_stress = shell("run-as", package, "cat", "files/crowd-qa.json", check=False)
            if raw_stress.startswith("{"):
                stress = json.loads(raw_stress)
                if [x["minimum_roster"] for x in stress["rows"]] != [30, 60, 100, 150]:
                    raise RuntimeError("Android crowd populations differ from the requested matrix")
                if not all(x["frames"] > 1 and x["physics_steps"] == 360 for x in stress["rows"]):
                    raise RuntimeError("Missing Android crowd timing samples")
                return stress
            time.sleep(1)
        raise RuntimeError("Android crowd research trace unavailable")

    def test_variant(suffix, package, expect_billing, use_splits=False):
        guard()
        apk = (
            BUILD
            / "android"
            / ("VOLLEYWAKE-" + suffix + (".aab" if use_splits else ".apk"))
        )
        sha = hashlib.sha256(apk.read_bytes()).hexdigest()
        if use_splits:
            archive = (
                BUILD
                / "qa/bundles"
                / ("verification.apks" if suffix == "verification-release" else "production.apks")
            )
            with tempfile.TemporaryDirectory(dir=OUT) as tmp:
                work = Path(tmp)
                spec = work / "device.json"
                spec.write_text(
                    json.dumps(
                        {
                            "supportedAbis": ["x86_64"],
                            "supportedLocales": ["en"],
                            "screenDensity": DENSITY,
                            "sdkVersion": 36,
                        }
                    ),
                    encoding="utf8",
                )
                extracted = work / "selected"
                subprocess.run(
                    [
                        "java",
                        "-jar",
                        str(ROOT / "build/phase-6/vendor/bundletool-all-1.18.3.jar"),
                        "extract-apks",
                        "--apks=" + str(archive),
                        "--device-spec=" + str(spec),
                        "--output-dir=" + str(extracted),
                    ],
                    check=True,
                    capture_output=True,
                )
                paths = list(extracted.rglob("*.apk"))
                if not any("assetPackInstallTime" in part.name for part in paths):
                    raise RuntimeError("Missing install-time game asset split")
                installed = adb("-s", SERIAL, "install-multiple", "-r", *paths)
        else:
            installed = adb("-s", SERIAL, "install", "-r", apk)
        if b"Success" not in installed:
            raise RuntimeError("Private installation failed")
        origins = shell("pm", "path", package).splitlines()
        if (
            not use_splits
            and shell("sha256sum", origins[0].removeprefix("package:")).split()[0]
            != sha
        ):
            raise RuntimeError("Installed APK bytes differ")
        if shell("pm", "clear", package) != "Success":
            raise RuntimeError("Fresh private QA data was unavailable")
        offline = suffix in ("research-debug", "production-local")
        if offline:
            shell("cmd", "connectivity", "airplane-mode", "enable")
            shell("svc", "wifi", "disable")
            for _ in range(15):
                network = shell("dumpsys", "connectivity")
                if re.search(r"Active default network:\s*(?:none|null)", network, re.IGNORECASE):
                    break
                time.sleep(0.5)
            else:
                raise RuntimeError("Unable to establish offline state on the private emulator")
        shell("am", "force-stop", package)
        shell("logcat", "-c")
        launch = shell(
            "am", "start", "-W", "-n", package + "/com.godot.game.GodotAppLauncher"
        )
        if "Status: ok" not in launch:
            raise RuntimeError(launch)
        _, cx, play_y, scale = menu()
        meminfo = shell("dumpsys", "meminfo", package)
        pss = re.search(r"TOTAL PSS:\s*(\d+)", meminfo)
        timing = {
            key: int(ms)
            for key, ms in re.findall(r"(TotalTime|WaitTime):\s*(\d+)", launch)
        }
        if not pss or "TotalTime" not in timing:
            raise RuntimeError("Cold start or menu memory measurement unavailable")

        def touch_screen(stage, x, y, done):
            for attempt in range(5):
                tap(x, y)
                for _ in range(3):
                    current = frame()
                    if done(current):
                        (OUT / (suffix + "-" + stage + ".png")).write_bytes(
                            png(current)
                        )
                        return current
                    time.sleep(0.4)
            (OUT / (suffix + "-" + stage + "-failure.png")).write_bytes(png(current))
            raise RuntimeError(f"{stage} was not reached by touch")

        # The OS surface is 720 x 1280 for both private images. Sample the filled tab backgrounds.
        touch_screen(
            "store", cx + 118 * scale, play_y + 435 * scale, lambda im: teal(im.getpixel((96, 320)))
        )
        premium = touch_screen(
            "premium", WIDTH / 2, 335, lambda im: teal(im.getpixel((295, 320)))
        )
        touch_screen(
            "costume",
            175,
            490,
            lambda im: changed(premium, im) and not teal(im.getpixel((295, 320))),
        )

        control_samples = {}
        if offline:
            shell("am", "force-stop", package)
            shell("am", "start", "-W", "-n", package + "/com.godot.game.GodotAppLauncher")
            before, x, y, _ = menu()
            touch_screen("offline-play", x, y, lambda im: changed(before, im) and not teal(im.getpixel((round(x), round(y)))))
            if profiles and suffix == "research-debug":
                control_samples = touch_reticle()
            shell("cmd", "connectivity", "airplane-mode", "disable")
            shell("svc", "wifi", "enable")
        uid_list = shell("cmd","package","list","packages","-U",package)
        uid = re.search(r"^package:"+re.escape(package)+r"\s+uid:(\d+)\s*$",uid_list,re.M)
        if not uid: raise RuntimeError("Cannot identify installed application UID")
        logs = shell(
            "logcat",
            "--uid="+uid.group(1),
            "-d",
            "-v",
            "brief",
            "VolleyBilling:I",
            "godot:I",
            "AndroidRuntime:E",
            "*:S",
        )
        (OUT / (suffix + "-native.log")).write_text(logs, encoding="utf8")
        failures = []
        shader_warnings = 0
        for line in logs.splitlines():
            if "SCRIPT ERROR" in line or "FATAL EXCEPTION" in line:
                failures.append(line)
            elif re.search(r"E/godot\b", line, re.IGNORECASE):
                payload = line.partition(":")[2].strip()
                if payload == "WARNING: Failed to load cached shader, recompiling.":
                    shader_warnings += 1
                elif payload and not (
                    shader_warnings
                    and "at: _load_from_cache (drivers/gles3/shader_gles3.cpp:"
                    in payload
                ):
                    failures.append(line)
        if failures:
            raise RuntimeError(
                "Runtime errors in Android log: " + " | ".join(failures[:5])
            )
        lifecycle = shell(
            "logcat",
            "-d",
            "-v",
            "brief",
            "ActivityManager:I",
            "ActivityTaskManager:I",
            "libc:F",
            "DEBUG:I",
            "AndroidRuntime:E",
            "*:S",
        )
        relevant = [
            line
            for line in lifecycle.splitlines()
            if package in line or "Fatal signal" in line
        ]
        (OUT / (suffix + "-activity.log")).write_text(
            "\n".join(relevant), encoding="utf8"
        )
        activity = shell("dumpsys", "activity", "activities")
        resumed = any(
            package + "/" in line and "resumedactivity" in line.lower()
            for line in activity.splitlines()
        )
        if not resumed:
            raise RuntimeError(
                "Game did not remain resumed: " + "; ".join(relevant[-4:])
            )
        events = re.findall(
            r"VolleyBilling[^:]*:\s*(connection code=-?\d+ state=\w+|(?:products|purchases) code=-?\d+ state=)",
            logs,
        )
        if expect_billing != bool(events):
            raise RuntimeError(
                f"Unexpected billing connection evidence {events!r} for {suffix}"
            )
        renderer = [
            ln.partition(": ")[-1]
            for ln in logs.splitlines()
            if "OpenGL" in ln and ("Compatibility" in ln or "Using Device" in ln)
        ]
        row = {
            "file": apk.name,
            "sha256": sha,
            "package": package,
            "installed_split_count": len(origins),
            "sdk_billing_expected": expect_billing,
            "billing_events": events,
            "renderer": renderer,
            "am_start_cold_ms": timing,
            "menu_total_pss_kib": int(pss[1]),
            "offline_market_and_play": offline,
            "touch_reticle_spokes": control_samples,
            "market_open": True,
            "premium_open": True,
            "costume_open": True,
            "process_alive": True,
            "gles_cache_recompiles": shader_warnings,
        }
        if profiles and suffix == "research-debug":
            from premium_cadence import sample_quality

            row["active_costume_by_quality"] = sample_quality(
                shell, tap, menu, frame, package
            )
            row["crowd_stress"] = crowd_sample(package)
        print(
            f"{suffix}: market, premium and costume screens rendered, Billing events {events}",
            flush=True,
        )
        return row

    # The 16 KiB image is the public Google APIs image, without a Play Store account.
    tag = "google_apis_playstore" if play_store else "google_apis_ps16k"
    image_path = f"system-images/android-36/{tag}/x86_64/"
    if not (sdk / image_path / "system.img").is_file():
        raise FileNotFoundError(f"Install system-images;android-36;{tag};x86_64")
    for port in (PORT, PORT + 1, ADB_PORT):
        with socket.socket() as test:
            test.bind(("127.0.0.1", port))
    with tempfile.TemporaryDirectory(prefix="avd-", dir=OUT) as scratch:
        avd_home = Path(scratch).resolve()
        if avd_home.parent != OUT.resolve():
            raise RuntimeError("Unexpected temporary location")
        avd = avd_home / (NAME + ".avd")
        avd.mkdir()
        config = {
            "AvdId": NAME,
            "avd.ini.displayname": NAME,
            "abi.type": "x86_64",
            "hw.cpu.arch": "x86_64",
            "hw.cpu.ncore": 3,
            "hw.ramSize": 3072,
            "hw.lcd.width": WIDTH,
            "hw.lcd.height": HEIGHT,
            "hw.lcd.density": DENSITY,
            "hw.gpu.enabled": "yes",
            "hw.gpu.mode": "host",
            "hw.keyboard": "yes",
            "hw.mainKeys": "no",
            "disk.dataPartition.size": "3G",
            "image.sysdir.1": image_path,
            "PlayStore.enabled": str(play_store).lower(),
            "tag.id": "google_apis_playstore" if play_store else "google_apis",
        }
        (avd / "config.ini").write_text(
            "".join(f"{k}={v}\n" for k, v in config.items()), encoding="ascii"
        )
        (avd_home / (NAME + ".ini")).write_text(
            f"avd.ini.encoding=UTF-8\npath={avd}\ntarget=android-36\n", encoding="ascii"
        )
        env["ANDROID_AVD_HOME"] = str(avd_home)
        adb("start-server")
        with (OUT / "emulator.log").open("wb") as log:
            proc = subprocess.Popen(
                [
                    sdk / "emulator/emulator.exe",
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
                ],
                env=env,
                stdout=log,
                stderr=subprocess.STDOUT,
                creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
            )
            try:
                for _ in range(110):
                    if proc.poll() is not None:
                        raise RuntimeError("Private emulator exited while booting")
                    adb("connect", SERIAL, check=False)
                    if shell("getprop", "sys.boot_completed", check=False) == "1":
                        break
                    time.sleep(1.5)
                else:
                    raise RuntimeError("Private emulator did not boot")
                guard()
                shell("wm", "dismiss-keyguard")
                shell(
                    "settings",
                    "put",
                    "secure",
                    "immersive_mode_confirmations",
                    "confirmed",
                )
                output = {
                    "runtime": "Android Emulator",
                    "abi": shell("getprop", "ro.product.cpu.abi"),
                    "api": int(shell("getprop", "ro.build.version.sdk")),
                    "page_bytes": int(page_size),
                    "screen_px": [WIDTH, HEIGHT],
                    "density_dpi": DENSITY,
                    "play_store_installed": bool(
                        shell("pm", "path", "com.android.vending")
                    ),
                    "real_purchases": 0,
                    "variants": [],
                }
                variants = (
                    [("monetization-test", PACKAGE, True)]
                    if play_store
                    else [
                        ("research-debug", PACKAGE, False),
                        ("monetization-test", PACKAGE, True),
                        ("verification-release", PACKAGE + ".verification", True),
                    ]
                )
                if profiles_only:
                    variants = [("research-debug", PACKAGE, False)]

                def record():
                    (OUT / "runtime.json").write_text(
                        json.dumps(output, indent=2) + "\n", encoding="utf8"
                    )

                output["completed"] = False
                if languages:
                    from android_release_locales import check_languages
                    apk=BUILD/"android/VOLLEYWAKE-research-debug.apk"
                    output["installed_sha256"]=install_research(apk,"1.0.0")
                    output["languages"]=check_languages(shell,PACKAGE,menu,frame,tap,OUT)
                    output["completed"]=True
                    record()
                    return
                if offline_profile:
                    from android_offline_combat import exercise_offline

                    apk = BUILD / "android/VOLLEYWAKE-research-debug.apk"
                    install_research(apk, "1.0.0")
                    output["offline_career"] = exercise_offline(
                        shell, adb, SERIAL, PACKAGE, menu, frame, tap, png, OUT, offline_profile
                    )
                    output["completed"] = True
                    record()
                    return
                if compare_crowds:
                    from premium_cadence import sample_quality

                    candidate = BUILD / "android/VOLLEYWAKE-research-debug.apk"
                    runs = []
                    output["crowd_comparison"] = runs
                    # Reverse the sample order in the second pair to expose warm-up and host drift.
                    for version, apk in (("0.10.1", compare_crowds), ("1.0.0", candidate),
                                         ("1.0.0", candidate), ("0.10.1", compare_crowds)):
                        digest = install_research(apk, version)
                        shell("am", "start", "-W", "-n", PACKAGE + "/com.godot.game.GodotAppLauncher")
                        menu()
                        stress = crowd_sample(PACKAGE)
                        normal_digest = digest
                        if seeded_normal:
                            seeded = json.loads((BUILD/"qa/seeded-builds.json").read_text())[version]
                            normal_digest = install_research(BUILD/f"qa/seeded-{version}.apk", version)
                            if normal_digest != seeded["sha256"] or seeded["seed"] != 49370:
                                raise RuntimeError("Ordinary campaign seed build mismatch")
                        quality = sample_quality(
                            shell, tap, menu, frame, PACKAGE, qualities=("standard","low"), combat_only=True,
                        )
                        low = quality["low"].get("station_combat", {})
                        if low.get("windows", 0) < 2:
                            raise RuntimeError("Missing active combat comparison after the stress sample")
                        normal = quality["standard"].get("station_combat", {})
                        if normal.get("windows", 0) < 2:
                            raise RuntimeError("Missing standard-quality combat sample")
                        runs.append({"version": version, "sha256": digest, "stress": stress,
                                     "normal_sha256": normal_digest, "normal_seed": 49370 if seeded_normal else None,
                                     "standard_combat": normal, "low_combat": low})
                        print(version, [round(row["fps"], 2) for row in stress["rows"]], flush=True)
                        record()
                    output["completed"] = True
                    record()
                    return
                for suffix, package, has_billing in variants:
                    output["variants"].append(
                        test_variant(suffix, package, has_billing)
                    )
                    record()
                if probe:
                    if b"Success" not in adb(
                        "-s", SERIAL, "install", "-r", probe.resolve()
                    ):
                        raise RuntimeError(
                            "Unable to install the isolated test instrument"
                        )
                    result = shell(
                        "am",
                        "instrument",
                        "-w",
                        "com.gerigonder.billingtest/.Probe",
                    )
                    if "INSTRUMENTATION_CODE: -1" not in result:
                        raise RuntimeError("Play Billing instrumentation failed")
                    output["billing_library_instrument"] = {
                        key: int(value)
                        for key, value in re.findall(
                            r"INSTRUMENTATION_RESULT: (billing_[a-z_]+)=(-?\d+)", result
                        )
                    }
                    if len(output["billing_library_instrument"]) != 5:
                        raise RuntimeError(
                            "Missing real Play Billing connection, product or ownership response"
                        )
                if bundle_splits:
                    for suffix, package, has_billing in (
                        ("verification-release", PACKAGE + ".verification", True),
                        ("production-local", PACKAGE, True),
                    ):
                        shell("am", "force-stop", package)
                        if b"Success" not in adb("-s", SERIAL, "uninstall", package):
                            raise RuntimeError(
                                "Unable to replace the private QA installation"
                            )
                        output["variants"].append(
                            test_variant(suffix, package, has_billing, True)
                        )
                if profiles:
                    measured = output["variants"][0].get(
                        "active_costume_by_quality", {}
                    )
                    quality_ok = all(
                        isinstance(measured.get(level, {}).get(view), dict)
                        and measured[level][view].get("n", 0) > 0
                        for level in ("low", "standard", "high")
                        for view in ("crystal_store", "active_inferno_hangar", "station_combat")
                    )
                    output["quality_completed"] = quality_ok
                    if not quality_ok:
                        record()
                        raise RuntimeError(
                            "Requested SurfaceFlinger quality samples are incomplete"
                        )
                if baseline_apk:
                    baseline_hash = install_research(baseline_apk, "0.9.1")
                    from premium_cadence import sample_quality

                    control = sample_quality(shell, tap, menu, frame, PACKAGE)
                    for quality in ("low", "standard", "high"):
                        combat = control.get(quality, {}).get("station_combat", {})
                        if combat.get("n", 0) < 1:
                            raise RuntimeError("Paired combat samples unavailable for " + quality)
                    output["paired_baseline"] = {
                        "version": "0.9.1",
                        "sha256": baseline_hash,
                        "quality": control,
                    }
                output["completed"] = True
                record()
            finally:
                if shell("getprop", "ro.boot.qemu.avd_name", check=False) == NAME:
                    shell("reboot", "-p", check=False)
                try:
                    proc.wait(timeout=25)
                except subprocess.TimeoutExpired:
                    proc.terminate()
                    proc.wait(timeout=15)
                # On Windows the emulator launcher can exit while its private QEMU process still holds cache.img.
                import psutil

                for owned in psutil.process_iter(["name", "cmdline"]):
                    args = owned.info["cmdline"] or []
                    if (
                        owned.info["name"] == "qemu-system-x86_64-headless.exe"
                        and "-avd" in args
                        and args[args.index("-avd") + 1] == NAME
                        and "-port" in args
                        and args[args.index("-port") + 1] == str(PORT)
                    ):
                        owned.terminate()
                        owned.wait(timeout=15)
                adb("kill-server", check=False)


def png(frame):
    with io.BytesIO() as out:
        frame.save(out, format="PNG")
        return out.getvalue()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sdk", type=Path, default=ROOT / "build/phase-6/android-sdk")
    parser.add_argument(
        "--probe",
        type=Path,
        help="Optional debug-signed Play Billing price and ownership probe",
    )
    parser.add_argument(
        "--bundle-splits",
        action="store_true",
        help="Verify bundletool release splits after APKs",
    )
    parser.add_argument(
        "--play-store",
        action="store_true",
        help="Run monetization APK on a fresh 4 KiB Play Store image without signing in",
    )
    parser.add_argument(
        "--profiles",
        action="store_true",
        help="Measure real SurfaceFlinger presentation with all three quality presets",
    )
    parser.add_argument(
        "--profiles-only",
        action="store_true",
        help="Run only the release research APK quality comparison on a fresh 16 KiB emulator",
    )
    parser.add_argument("--run-label", default="", help="Keep evidence from different builds in separate directories")
    parser.add_argument("--offline-profile", type=Path, help="Exercise a legitimately equipped career profile with networking off on the disposable research AVD")
    parser.add_argument("--baseline-apk", type=Path, help="Measure the previous research APK on the same private 16 KiB device")
    parser.add_argument(
        "--compare-crowds", type=Path, metavar="BASELINE_APK",
        help="Compare two rounds of the same 30/60/100/150-enemy stress on the private emulator",
    )
    parser.add_argument("--seeded-normal", action="store_true", help="Use identical seed 49370 in the ordinary comparison battles")
    parser.add_argument("--languages",action="store_true",help="Verify fresh OS locales, in-game switching and persisted preference")
    args = parser.parse_args()
    if args.seeded_normal and not args.compare_crowds:
        parser.error("--seeded-normal requires --compare-crowds")
    if args.compare_crowds and (args.profiles or args.profiles_only or args.bundle_splits
                                or args.play_store or args.probe or args.baseline_apk):
        parser.error("--compare-crowds runs by itself on the private 16 KiB research emulator")
    exercise(
        args.sdk.resolve(),
        probe=args.probe,
        bundle_splits=args.bundle_splits,
        play_store=args.play_store,
        profiles=args.profiles,
        profiles_only=args.profiles_only,
        run_label=args.run_label,
        baseline_apk=args.baseline_apk,
        compare_crowds=args.compare_crowds,
        seeded_normal=args.seeded_normal,
        offline_profile=args.offline_profile,
        languages=args.languages,
    )
