"""Persist presentation choices through the release UI on the dedicated split AVD."""

import io
import json
import time
from PIL import Image, ImageChops
import android_phase_four as device
import android_phase_five as ads
import android_phase_six as qa


def shot(p):
    return Image.open(io.BytesIO(p.adb("exec-out", "screencap", "-p"))).convert("RGB")


def display(p):
    ref = qa.ReferenceInput(p.serial)
    ref.calibrate()
    ref.tap(954, 280)
    center = 1268 + ref.dy
    p.tap(540, center - 805 + 1168 + 58)
    return center


def main():
    p = device.Probe("127.0.0.1:5579")
    assert p.sh("getprop", "ro.boot.qemu.avd_name") == "GeriGonder_P6_splits"
    out = device.ROOT / "build/phase-6/qa/release-runtime"
    p.sh("am", "force-stop", device.PKG)
    p.launch()
    old = ads.frames(p)
    center = display(p)
    before = shot(p)
    for y in (228, 228, 358, 358):
        p.tap(540, center - 360 + y + 58)
    selected = shot(p)
    selected.save(out / "display-selected.png")
    crop = (330, center - 360 + 230, 756, center - 360 + 475)
    assert ImageChops.difference(before.crop(crop), selected.crop(crop)).getbbox()
    p.sh("am", "force-stop", device.PKG)
    p.launch()
    time.sleep(5)
    current = ads.frames(p)
    center = display(p)
    saved = shot(p)
    saved.save(out / "display-reopened.png")
    assert not ImageChops.difference(saved.crop(crop), selected.crop(crop)).getbbox()
    (out / "display.json").write_text(
        json.dumps(
            {
                "persisted_label_pixels": True,
                "initial_surface": old,
                "selected_surface": current,
            },
            indent=2,
        )
    )
    p.sh("am", "force-stop", device.PKG)


if __name__ == "__main__":
    main()
