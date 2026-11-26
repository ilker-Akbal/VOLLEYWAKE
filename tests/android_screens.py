"""Exercise OS cutout/navigation layouts on the disposable release split AVD."""

import argparse
import io
import json
import time
from PIL import Image, ImageChops
import android_phase_four as device

PKG = device.PKG
NAV = "com.android.internal.systemui.navbar."
CUT = "com.android.internal.display.cutout.emulation."
CASES = [
    (720, 1280, 320, "threebutton", ""),
    (720, 1440, 320, "gestural", "corner"),
    (1080, 2340, 440, "gestural", "tall"),
    (1080, 2400, 420, "threebutton", "hole"),
    (1440, 3360, 560, "gestural", "hole"),
    (1600, 2560, 240, "threebutton", ""),
]


def snap(p):
    return Image.open(io.BytesIO(p.adb("exec-out", "screencap", "-p"))).convert("RGB")


def gear(im):
    w, h = im.size
    for x in [int(w * f) for f in (0.85, 0.86, 0.83, 0.81, 0.78)]:
        run = []
        for y in range(int(h * 0.01), int(h * 0.30)):
            rgb = im.getpixel((x, y))
            if sum(abs(v - t) for v, t in zip(rgb, (21, 43, 58))) < 10:
                run.append(y)
            else:
                if len(run) >= w * 0.044:
                    return x, (run[0] + run[-1]) // 2
                run = []
    return None


def main(serial):
    p = device.Probe(serial)
    assert p.sh("getprop", "ro.boot.qemu.avd_name") == "GeriGonder_P6_splits"
    initial = p.sh("cmd", "overlay", "list")
    original = [
        line[4:].strip()
        for line in initial.splitlines()
        if line.startswith("[x]") and NAV in line
    ]
    size = p.sh("wm", "size")
    density = p.sh("wm", "density")
    rows = []
    out = device.ROOT / "build/phase-6/qa/android-screens"
    out.mkdir(parents=True, exist_ok=True)
    try:
        for w, h, dpi, nav, cut in CASES:
            p.sh("am", "force-stop", PKG)
            p.sh("wm", "size", f"{w}x{h}")
            p.sh("wm", "density", dpi)
            p.sh("cmd", "overlay", "enable-exclusive", "--category", NAV + nav)
            if cut:
                p.sh("cmd", "overlay", "enable", CUT + cut)
            time.sleep(1)
            p.sh("am", "start", "-W", "-n", device.ACTIVITY)
            name = f"{w}x{h}-{nav}"
            for _ in range(12):
                time.sleep(1)
                menu = snap(p)
                button = gear(menu)
                if button:
                    break
            assert button and menu.size == (w, h), name
            menu.save(out / (name + "-menu.webp"))
            p.tap(*button, delay=0.6)
            panel = snap(p)
            panel.save(out / (name + "-settings.webp"))
            delta = ImageChops.difference(menu, panel).resize((24, 40))
            difference = sum(max(pixel) > 10 for pixel in delta.getdata()) / 960
            overlays = p.sh("cmd", "overlay", "list")
            assert "[x] " + NAV + nav in overlays
            if cut:
                assert "[x] " + CUT + cut in overlays
            rows.append(
                {
                    "resolution": [w, h],
                    "dpi": dpi,
                    "nav": nav,
                    "cutout": cut,
                    "menu_hit": button,
                    "settings_changed_fraction": difference,
                    "wm_size": p.sh("wm", "size"),
                    "wm_density": p.sh("wm", "density"),
                    "alive": bool(p.sh("pidof", PKG)),
                }
            )
            (out / "results.json").write_text(json.dumps(rows, indent=2))
            assert difference > 0.1
            if cut:
                p.sh("cmd", "overlay", "disable", CUT + cut)
    finally:
        for cut in {case[-1] for case in CASES if case[-1]}:
            p.sh("cmd", "overlay", "disable", CUT + cut, optional=True)
        for nav in original:
            p.sh("cmd", "overlay", "enable-exclusive", "--category", nav, optional=True)
        p.sh(
            "wm",
            "size",
            size.split("Override size:")[-1].strip()
            if "Override size:" in size
            else "reset",
        )
        p.sh(
            "wm",
            "density",
            density.split("Override density:")[-1].strip()
            if "Override density:" in density
            else "reset",
        )
        p.sh("am", "force-stop", PKG)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--serial", default="127.0.0.1:5579")
    main(parser.parse_args().serial)
