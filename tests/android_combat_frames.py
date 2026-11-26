"""Sample three SurfaceFlinger windows in release battles on the 16 KiB QA device."""

import json
import time
from PIL import Image, ImageChops
import android_display as settings
import android_phase_four as device
import android_phase_five as ads
import android_phase_six as qa


def main():
    p = device.Probe("127.0.0.1:5579")
    assert p.sh("getprop", "ro.boot.qemu.avd_name") == "GeriGonder_P6_splits"
    out = device.ROOT / "build/phase-6/qa/release-runtime"
    p.launch()
    center = settings.display(p)
    crop = (330, center - 130, 756, center + 115)
    initial = settings.shot(p).crop(crop)
    low = Image.open(out / "display-reopened.png").convert("RGB").crop(crop)
    if not ImageChops.difference(initial, low).getbbox():
        p.tap(540, center - 360 + 228 + 58)
        p.tap(540, center - 360 + 358 + 58)
    settings.shot(p).save(out / "standard-60.png")
    result = {}
    for mode in ("classic", "prism_storm"):
        p.sh("am", "force-stop", device.PKG)
        p.launch()
        ref = qa.ReferenceInput(p.serial)
        ref.calibrate()
        if mode == "classic":
            ref.tap(520, 2140, 0.15)
        else:
            ref.tap(290, 1940)
            ref.tap(755, 811)
            settings.shot(p).save(out / "prism-course.png")
            ref.tap(540, 1824, 0.15)
        ref.sh("input", "motionevent", "DOWN", 540, 845)
        samples = []
        for i in range(3):
            time.sleep(2.4)
            samples.append(ads.frames(p))
            if i == 1:
                settings.shot(p).save(out / (mode + "-battle.png"))
        ref.sh("input", "motionevent", "UP", 540, 845)
        assert all(samples)
        result[mode] = {"surface": samples, "pss_kib": ads.memory(p)}
        (out / "combat.json").write_text(json.dumps(result, indent=2))
    p.sh("am", "force-stop", device.PKG)


if __name__ == "__main__":
    main()
