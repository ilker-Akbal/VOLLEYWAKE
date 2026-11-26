"""Exercise real packages on an isolated 1080x2400 API 36 AVD. Only emulator serials are accepted."""

import argparse
import io
from PIL import Image
import json
import re
import time
import xml.etree.ElementTree as ET

import android_phase_four as device
import android_phase_five as ads
from android_phase_four import PKG, ROOT


class ReferenceInput(device.Probe):
    # Derive the system-inset offset from the actual menu's wide teal launch button.
    dy = 0

    def calibrate(self):
        for _ in range(12):
            if self._read_button():
                return
            time.sleep(2)
        self.snap("menu-calibration")
        raise ValueError("Launch button not visible for touch calibration")

    def _read_button(self):
        im = Image.open(io.BytesIO(self.adb("exec-out", "screencap", "-p"))).convert(
            "RGB"
        )
        rows = []
        for y in range(im.height * 3 // 4, im.height):
            r, g, b = im.getpixel((im.width * 2 // 3, y))
            if g > 180 and g - r > 60 and b > 140:
                rows.append(y)
        if len(rows) < 55:
            return False
        self.dy = (min(rows) + max(rows)) // 2 - 2140
        return True

    def tap(self, x, y, delay=0.3):
        super().tap(x, y + self.dy, delay)

    def sh(self, *args, optional=False):
        if args[:2] == ("input", "motionevent"):
            args = (*args[:-1], int(args[-1]) + self.dy)
        return super().sh(*args, optional=optional)


def tutorial(p):
    p.tap(520, 2140, 0.4)
    for _ in range(3):
        p.sh("input", "motionevent", "DOWN", 540, 845)
        time.sleep(4.2)
        p.sh("input", "motionevent", "MOVE", 822, 975)
        time.sleep(0.5)
        p.sh("input", "motionevent", "UP", 822, 975)
        time.sleep(1.4)
        if p.profile().get("trained"):
            return p.finish_active(0)
    p.snap("failed-tutorial")
    raise AssertionError("Tutorial did not complete through touch input")


def natural(p):
    old = p.profile()["runs"]
    p.tap(520, 2140, 0.3)
    p.sh("input", "motionevent", "DOWN", 540, 845)
    time.sleep(4.1)
    combat = ads.memory(p)
    early = ads.frames(p)
    p.sh("input", "motionevent", "UP", 540, 845)
    time.sleep(4)
    later = ads.frames(p)
    for _ in range(75):
        data = p.profile()
        if data.get("runs", 0) > old:
            assert data["receipt"]["natural"] and data["receipt"]["base"] > 0
            return combat, data, {"opening": early, "later": later}
        im = Image.open(io.BytesIO(p.adb("exec-out", "screencap", "-p"))).convert("RGB")
        top = 1268 + p.dy - 522
        buttons = [im.getpixel((190, top + dy)) for dy in (335, 579, 823)]
        if all(
            sum(abs(actual - ref) for actual, ref in zip(rgb, (21, 43, 58))) < 24
            for rgb in buttons
        ):
            p.tap(540, 1070)
        time.sleep(1.4)
    p.snap("failed-natural")
    raise AssertionError("Natural run did not settle")


def install(p, variant, phase=6):
    file = ROOT / f"build/phase-{phase}/android/GeriGonder-{variant}-debug.apk"
    assert b"Success" in p.adb("install", "-r", file)
    assert f"versionName=0.{phase}.0" in p.sh("dumpsys", "package", PKG)


def network(p, online):
    p.sh("cmd", "connectivity", "airplane-mode", "disable" if online else "enable")
    for kind in ("wifi", "data"):
        p.sh("svc", kind, "enable" if online else "disable")
    for _ in range(30):
        text = p.sh("dumpsys", "connectivity")
        if bool(re.search(r"Active default network:\s*\d", text, re.I)) == online:
            return
        time.sleep(1)
    raise RuntimeError("Requested AVD network state did not settle")


def form(p):
    path = "/data/local/tmp/gerigonder-form.xml"
    if "dumped" not in p.sh("uiautomator", "dump", path, optional=True).lower():
        return {}
    dom = p.sh("cat", path, optional=True)
    if "<?xml" not in dom or "</hierarchy>" not in dom:
        return {}
    tree = ET.fromstring(dom[dom.index("<?xml") : dom.index("</hierarchy>") + 12])
    buttons = {}
    for node in tree.iter("node"):
        label = (node.get("text") or node.get("content-desc") or "").strip().lower()
        coords = list(map(int, re.findall(r"\d+", node.get("bounds", ""))))
        if label and len(coords) == 4:
            buttons[label] = (
                (coords[0] + coords[2]) // 2,
                (coords[1] + coords[3]) // 2,
            )
    return buttons


def choose(p, words):
    buttons = form(p)
    for word in words:
        if word in buttons:
            p.tap(*buttons[word])
            return word
    return ""


def population(p):
    rows = p.sh("ps", "-A", "-o", "NAME").splitlines()
    return {
        "pss_kib": ads.memory(p),
        "device_webview_sandbox_processes": sum("sandboxed_process" in x for x in rows),
    }


def exercise(p, expected, case):
    out = ROOT / f"build/phase-6/qa/android-{expected}"
    out.mkdir(parents=True, exist_ok=True)
    device.OUT = ads.OUT = out
    assert (
        p.sh("getprop", "ro.boot.qemu") == "1"
        or p.sh("getprop", "ro.kernel.qemu") == "1"
    )
    page = int(p.sh("getconf", "PAGE_SIZE"))
    assert page == expected, (page, expected)
    result = {
        "page_size": page,
        "api": p.sh("getprop", "ro.build.version.sdk"),
        "abi": p.sh("getprop", "ro.product.cpu.abi"),
        "form": {},
        "stages": {},
    }
    legacy = ReferenceInput(p.serial)

    def save():
        (out / "results.json").write_text(json.dumps(result, indent=2), encoding="utf8")

    def mark(stage):
        result["stages"][stage] = population(p)
        save()

    try:
        if case != "upgrade":
            p.sh("wm", "size", "1080x2400")
            p.sh("wm", "density", "320")
        p.sh("wm", "dismiss-keyguard")
        p.sh("settings", "put", "secure", "immersive_mode_confirmations", "confirmed")
        network(p, False)
        if case == "upgrade":
            try:
                p.install(4)
            except (RuntimeError, AssertionError):
                if "versionName=0.4.0" not in p.sh("dumpsys", "package", PKG):
                    raise
                p.launch()
            legacy.calibrate()
            saved = tutorial(legacy)
            install(p, "adfree", 5)
            p.launch()
            assert p.profile()["crystals"] == saved["crystals"]
            p.sh("am", "force-stop", PKG)
        install(p, "adfree")
        result["adfree_startup"] = ads.startup(p)
        for attempt in range(3):
            try:
                legacy.calibrate()
                break
            except ValueError:
                if attempt == 2:
                    raise
                time.sleep(3)
        result["calibration_y"] = legacy.dy
        if case == "upgrade":
            for key in (
                "runs",
                "owned",
                "selected",
                "trained",
                "records",
                "crystals",
                "achieved",
            ):
                assert p.profile()[key] == saved[key], key
            result["migration"] = "0.4.0 -> 0.5.0 -> 0.6.0"
        else:
            if not p.profile().get("trained"):
                tutorial(legacy)
            assert p.profile()["trained"]
            result["tutorial"] = True
        mark("adfree_offline_menu")
        combat, saved, frames = natural(legacy)
        result["adfree_play"] = {
            "wallet": saved["crystals"],
            "runs": saved["runs"],
            "combat_pss_kib": combat,
            "surface": frames,
        }
        p.sh("am", "force-stop", PKG)
        p.launch()
        assert p.profile()["receipt"] == saved["receipt"]
        for _ in range(4):
            p.sh("input", "keyevent", "KEYCODE_HOME")
            p.sh("am", "start", "-n", device.ACTIVITY)
            time.sleep(0.5)
        result["background_cycles"] = 4
        save()
        install(p, "adtest")
        p.sh("logcat", "-c")
        p.launch()
        time.sleep(5)
        result["offline_ump"] = [
            x
            for x in p.sh("logcat", "-d", "-s", "GeriUMP:I").splitlines()
            if "status=" in x
        ][-1:]
        mark("adtest_offline_menu")
        network(p, True)
        p.sh("am", "force-stop", PKG)
        p.sh("logcat", "-c")
        p.sh(
            "am",
            "start",
            "-W",
            "-n",
            device.ACTIVITY,
            "--ez",
            "geri_ump_eea",
            "true",
            "--ez",
            "geri_ump_reset",
            "true",
        )
        for _ in range(16):
            if ads.events(p) or form(p).keys() & {
                "consent",
                "do not consent",
                "manage options",
                "agree",
                "accept all",
            }:
                break
            time.sleep(1)
        p.snap("ump-first-launch")
        first = choose(
            p,
            ["do not consent", "reject all", "deny", "consent", "accept all", "agree"],
        )
        result["form"]["initial_action"] = first or None
        time.sleep(2)
        result["form"]["native_status"] = [
            x.split("status=", 1)[1]
            for x in p.sh("logcat", "-d", "-s", "GeriUMP:I").splitlines()
            if "status=" in x
        ]
        result["form"]["can_request_event"] = ads.events(p)
        if first:
            legacy.tap(954, 280)
            p.snap("privacy-settings")
            # 1900-unit card with research and native privacy buttons.
            p.tap(540, 1750)
            time.sleep(2)
            changed = choose(
                p,
                ["consent", "accept all", "agree"]
                if "not" in first or "reject" in first or first == "deny"
                else ["do not consent", "reject all", "deny"],
            )
            result["form"]["changed_choice"] = changed or None
            p.sh("input", "keyevent", "KEYCODE_BACK")
        mark("ump_menu")
        assert "sdk_initialized" not in ads.events(
            p
        ) and "ad_load_started" not in ads.events(p)
        if case == "upgrade":
            return
        combat, saved, frames = natural(legacy)
        result["adtest_battle"] = {"pss_kib": combat, "surface": frames}
        offer = ads.wait_event(p, "reward_offer_available", 40)
        result["offer_ready"] = offer
        mark("eligible_result")
        if not offer:
            return
        wallet = saved["crystals"]
        legacy.tap(540, 1905)
        assert p.profile()["crystals"] == wallet and "ad_shown" not in ads.events(p)
        result["declined"] = True
        mark("ready_offer_discarded")
        _, saved, _ = natural(legacy)
        assert ads.wait_event(p, "reward_offer_available", 40, 1)
        wallet = saved["crystals"]
        legacy.tap(540, 1630)
        assert ads.wait_event(p, "ad_shown", 15)
        mark("fullscreen")
        p.sh("input", "keyevent", "KEYCODE_BACK")
        time.sleep(0.7)
        result["native_early_close_before_earned"] = "ad_closed" in ads.events(
            p
        ) and "reward_earned" not in ads.events(p)
        if "ad_closed" not in ads.events(p):
            p.snap("official-demo")
            ads.wait_event(p, "reward_earned", 65)
            ads.close_native(p)
        result["closed"] = ads.wait_event(p, "ad_closed", 12)
        mark("after_close")
        result["events"] = ads.events(p)
        result["bonus"] = p.profile()["crystals"] - wallet
        assert result["bonus"] == min(4, saved["receipt"]["base"]) * result[
            "events"
        ].count("reward_committed")
        time.sleep(3)
        mark("released")
        p.sh("input", "keyevent", "KEYCODE_HOME")
        mark("background")
        p.sh("am", "start", "-n", device.ACTIVITY)
        time.sleep(1)
        mark("foreground")
        p.snap("credited-result")
        legacy.tap(540, 1780)
        result["replay"] = bool(p.profile()["pending"])
        p.sh("am", "force-stop", PKG)
        network(p, False)
        p.launch()
        result["cached_consent_offline"] = [
            x.split("status=", 1)[1]
            for x in p.sh("logcat", "-d", "-s", "GeriUMP:I").splitlines()
            if "status=" in x
        ][-1:]
        assert p.profile()["crystals"] == wallet + result["bonus"]
        result["reward_persisted"] = True
    finally:
        log = p.sh("logcat", "-b", "crash", "-d", optional=True)
        result["game_crash_lines"] = [
            x[:200] for x in log.splitlines() if PKG in x or "linker" in x.lower()
        ]
        result["sdk_diagnostics"] = ads.summary(p)
        save()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--serial", default="emulator-5586")
    parser.add_argument("--expected", type=int, choices=(4096, 16384), default=16384)
    parser.add_argument("--case", choices=("native", "upgrade"), default="native")
    parser.add_argument("--new-readonly-avd")
    opt = parser.parse_args()
    if not re.fullmatch(r"(?:emulator-\d+|127\.0\.0\.1:\d+)", opt.serial):
        parser.error("An isolated emulator serial is required")
    device.OUT = ROOT / f"build/phase-6/qa/android-{opt.expected}"
    device.OUT.mkdir(parents=True, exist_ok=True)
    if opt.new_readonly_avd:
        with device.avd(opt.new_readonly_avd, int(opt.serial.split("-")[1])) as phone:
            exercise(phone, opt.expected, opt.case)
    else:
        exercise(device.Probe(opt.serial), opt.expected, opt.case)
