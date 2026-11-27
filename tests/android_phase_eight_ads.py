"""Verify Google demo ads through real touches on a dedicated Android 16 emulator."""

import argparse
import hashlib
import io
import json
import os
import re
import statistics
import time
import xml.etree.ElementTree as ET

from PIL import Image

import android_phase_five as ads
import android_phase_four as device
import android_phase_six as mobile

AVD = "GeriGonder_P8A_Ads16"
OUT = device.ROOT / "build/release/1.0.0/qa/ads-device"
APK = device.ROOT / "build/release/1.0.0/android/VOLLEYWAKE-monetization-test.apk"


def frame(p):
    return Image.open(io.BytesIO(p.adb("exec-out", "screencap", "-p"))).convert("RGB")


def stages(p):
    readings = [ads.memory(p) for _ in range(3)]
    return {"pss_kib": readings, "median_kib": statistics.median(readings)}


def web_bounds(p):
    path = "/data/local/tmp/volleywake-ad-check.xml"
    listing = p.sh("uiautomator", "dump", path, optional=True)
    if "dumped" not in listing.lower():
        return []
    root = ET.fromstring(p.sh("cat", path))
    return [node.get("bounds") for node in root.iter("node")
            if node.get("class") == "android.webkit.WebView"]


def events(p):
    log = p.sh("logcat", "-d", "-v", "epoch", "-s", "godot:I", "Godot:I")
    return [(float(t), event, int(value)) for t, event, value in
            re.findall(r"(?m)^\s*(\d+\.\d+)\s+.*?GERI_ADTEST (\w+) (-?\d+)", log)]


def bright_fraction(im, bounds):
    sample = im.crop(bounds).resize((160, 24))
    bright = sum(max(pixel) >= 172 for pixel in sample.getdata())
    return bright / (sample.width * sample.height)

def band(im, x, first, last, matches):
    longest = (0, 0)
    start = first
    for y in range(first, last + 1):
        if y < last and matches(*im.getpixel((x, y))):
            continue
        if y-start > longest[1]-longest[0]:
            longest = (start, y)
        start = y+1
    return longest


def teal(r, g, b):
    return g > 180 and g-r > 60 and b > 140


def battle_band(im):
    return band(im, im.width//2-155, im.height//2, im.height*82//100, teal)


def mark(p, name, report):
    frame(p).save(OUT / (name + ".png"))
    report["stages"][name] = stages(p)


def menu_check(p, report):
    for attempt in range(3):
        if ads.wait_event(p, "banner_space", 40): break
        if attempt < 2:
            p.sh("am","force-stop",device.PKG)
            p.launch()
    else: raise RuntimeError("No demo banner loaded in three foreground sessions")
    # This fixture is 1080×2400 at 2 px per dp with a 24 dp navigation inset.
    reserve = next(value for _at, event, value in reversed(events(p)) if event == "banner_space")
    height = reserve - 48 - 48
    bounds = (0, 2400 - 48 - height, 1080, 2400 - 48)
    if height <= 0 or height >= 1200:
        raise RuntimeError("Implausible native reservation")
    visible = False
    for _ in range(30):
        if bright_fraction(frame(p), bounds) > 0.10:
            visible = True
            break
        time.sleep(1)
    if not visible:
        frame(p).save(OUT / "banner-visibility-failure.png")
        raise RuntimeError("The demo creative was not visible in the screenshot")
    report["banner"] = {"reserved_px": reserve, "creative_rect_px": bounds,
                        "accessibility_webview_rects": web_bounds(p)}
    online = frame(p)
    report["banner"]["online_launch_y"] = battle_band(online)
    mark(p, "online-menu-banner", report)
    gear = band(online, 925, 5, 465, lambda r,g,b: abs(r-21) + abs(g-43) + abs(b-58) < 18)
    if gear[1]-gear[0] < 75:
        raise RuntimeError("The Settings button could not be located")
    p.tap(955, sum(gear)//2, 1)
    if web_bounds(p) or bright_fraction(frame(p),bounds)>0.1:
        raise AssertionError("Settings retained an ad view")
    mark(p, "settings-no-banner", report)
    try:
        mobile.network(p, False)
        previous = ads.events(p).count("banner_unavailable")
        p.sh("input", "keyevent", "KEYCODE_BACK")
        if not ads.wait_event(p, "banner_unavailable", 35, previous):
            raise RuntimeError("No failed load observed while offline")
        if web_bounds(p):
            raise AssertionError("A failed load retained an ad webview")
        offline = frame(p)
        if bright_fraction(offline, bounds) > 0.1:
            raise AssertionError("The offline menu still shows a creative in the previous slot")
        report["banner"]["offline_launch_y"] = battle_band(offline)
        mark(p, "offline-menu-no-banner", report)
    finally:
        mobile.network(p, True)


def launch_run(p):
    for _ in range(12):
        im = frame(p)
        top, bottom = battle_band(im)
        if 64 <= bottom-top <= 180:
            p.tap(im.width//2,(top+bottom)//2,0.8)
            return
        time.sleep(0.4)
    raise RuntimeError("The career Battle button was not visible")


def play_until(p, predicate, seconds):
    from android_offline_combat import contact, draft_visible
    # The centered portrait playfield in this 1080 x 2400 fixture is 1080 x 1920.
    def point(x,y): return round(x*1.5),240+round(y*1.5)
    held = False
    release_at = time.monotonic()+2.0
    end = time.monotonic()+seconds
    try:
        while time.monotonic()<end:
            profile = p.profile()
            if predicate(profile): return profile
            im = frame(p).crop((0,240,1080,2160)).resize((720,1280))
            if draft_visible(im):
                if held: p.sh("input","motionevent","UP",*point(420,410))
                held = False
                p.tap(*point(265,552),0.35)
                continue
            x,y = contact(im)
            p.sh("input","motionevent","MOVE" if held else "DOWN",*point(x,y))
            held = True
            if time.monotonic() >= release_at:
                dx,dy=x-360,y-640
                turned=point(round(360+.94*dx-.34*dy),round(640+.34*dx+.94*dy))
                p.sh("input","motionevent","MOVE",*turned)
                p.sh("input","motionevent","UP",*turned)
                held=False
                release_at=time.monotonic()+2.0
            time.sleep(0.13)
    finally:
        if held: p.sh("input","motionevent","UP",*point(420,410))
    frame(p).save(OUT / "combat-input-timeout.png")
    raise RuntimeError("The requested organic battle state was not reached")


def train_if_needed(p):
    if p.profile().get("hold_trained"): return
    launch_run(p)
    play_until(p,lambda profile:profile.get("hold_trained",False),130)
    p.sh("am","force-stop",device.PKG)
    p.launch()


def natural(p):
    before = p.profile().get("runs",0)
    start = time.monotonic()
    launch_run(p)
    profile=play_until(p,lambda current:current.get("runs",0)>before,150)
    receipt=profile["receipt"]
    return {"eligible_count":profile["interstitial_count"],"natural":receipt["natural"],
            "base_crystals":receipt["base"],"total_crystals":receipt["total"],
            "balance":profile["crystals"],"wall_seconds":round(time.monotonic()-start,2)}


def close(p, event):
    previous = ads.events(p).count(event)
    until = time.monotonic() + 65
    while time.monotonic() < until:
        if not mobile.choose(p, ["close", "close ad", "dismiss", "skip ad"]):
            p.sh("input", "keyevent", "KEYCODE_BACK")
        if ads.wait_event(p, event, 4, previous):
            return
    raise RuntimeError("The native close callback was not observed")


def reward_button(p):
    im = frame(p)
    rows = band(im, 220, 1000, 2050, teal)
    if not 82 <= rows[1]-rows[0] <= 164:
        raise RuntimeError("The primary results button could not be located")
    # Voluntary offer immediately above Play again; its ready event is required by the caller.
    return 540, sum(rows) // 2 - 140


def fullscreen_check(p, report):
    train_if_needed(p)
    for _ in range(9):
        previous = ads.events(p).count("interstitial_shown")
        row = natural(p)
        report["natural_results"].append(row)
        if ads.wait_event(p, "interstitial_shown", 1, previous):
            assert row["eligible_count"] % 3 == 0
            time.sleep(3)
            mark(p, "interstitial", report)
            close(p, "interstitial_closed")
            time.sleep(2)
            mark(p, "after-interstitial", report)
            if p.profile()["crystals"] != row["balance"]:
                raise AssertionError("Ordinary interstitial changed the balance")
            break
        p.sh("input", "keyevent", "KEYCODE_BACK")
        time.sleep(1.3)
    else:
        raise RuntimeError("No filled interstitial in nine real matches")
    p.sh("input", "keyevent", "KEYCODE_BACK")
    # Read the app's actual persisted anchor. Let the real interval elapse.
    while int(time.time()) < int(p.profile()["interstitial_time"]) + 121:
        time.sleep(2)
    previous = ads.events(p).count("reward_offer_available")
    row = natural(p)
    if not ads.wait_event(p, "reward_offer_available", 35, previous):
        raise RuntimeError("Rewarded demo was unavailable")
    previous = ads.events(p).count("ad_shown")
    p.tap(*reward_button(p))
    if not ads.wait_event(p, "ad_shown", 15, previous):
        raise RuntimeError("Voluntary reward did not show")
    time.sleep(2)
    mark(p, "rewarded", report)
    if not ads.wait_event(p, "reward_committed", 65):
        raise RuntimeError("No native earned callback")
    close(p, "ad_closed")
    time.sleep(2)
    mark(p, "after-rewarded", report)
    report["earned_crystals"] = p.profile()["crystals"] - row["balance"]
    assert report["earned_crystals"] == min(4, row["base_crystals"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--case", required=True, choices=("menu", "fullscreen"))
    parser.add_argument("--serial", default="127.0.0.1:5625")
    parser.add_argument("--adb-server-port", default="5057")
    args = parser.parse_args()
    os.environ["ANDROID_ADB_SERVER_PORT"] = args.adb_server_port
    p = device.Probe(args.serial)
    if p.sh("getprop", "ro.boot.qemu.avd_name") != AVD or p.sh("getconf", "PAGE_SIZE") != "16384":
        raise RuntimeError("Requires the isolated 16 KiB QA AVD")
    if not re.search(r"1080x2400\s*$", p.sh("wm", "size")) or not re.search(r"320\s*$", p.sh("wm", "density")):
        raise RuntimeError("QA input fixture needs 1080×2400 and density 320")
    OUT.mkdir(parents=True, exist_ok=True)
    device.OUT = ads.OUT = OUT
    p.sh("settings","put","secure","immersive_mode_confirmations","confirmed")
    assert b"Success" in p.adb("install", "-r", APK)
    p.sh("am", "force-stop", device.PKG)
    p.sh("logcat", "-c")
    p.launch()
    if not ads.wait_event(p, "placements_supported", 12):
        raise RuntimeError("Installed package did not identify as a native demo")
    report = {"apk_sha256": hashlib.sha256(APK.read_bytes()).hexdigest(),
              "source": "Automated Google demo units on Android 16 API 36, x86_64, 16 KiB",
              "stages": {}, "natural_results": []}
    try:
        (menu_check if args.case == "menu" else fullscreen_check)(p, report)
    finally:
        observed = events(p)
        if observed:
            report["events"] = [{"elapsed_s": round(t-observed[0][0], 3), "event": ev, "value": val}
                                for t, ev, val in observed]
        (OUT / ("native-" + args.case + ".json")).write_text(json.dumps(report, indent=2), encoding="utf8")


if __name__ == "__main__":
    main()

