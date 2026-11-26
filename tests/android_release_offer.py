"""Observe a real optional offer from the non-debug verification package, then decline."""

import json
import time
import android_phase_four as device
import android_phase_six as qa
from android_screens import snap


def near(pixel, color):
    return sum(abs(a - b) for a, b in zip(pixel, color)) < 8


def verify(serial):
    p = device.Probe(serial)
    assert p.sh("getprop", "ro.boot.qemu.avd_name") == "GeriGonder_P6_splits"
    out = device.ROOT / "build/phase-6/qa/release-runtime"
    (out / "offer.json").unlink(missing_ok=True)
    pkg = device.PKG + ".verification"
    qa.network(p, True)
    p.sh("am", "force-stop", pkg)
    p.sh("am", "start", "-W", "-n", pkg + "/com.godot.game.GodotAppLauncher")
    time.sleep(4)
    ref = qa.ReferenceInput(serial)
    ref.calibrate()
    ref.tap(520, 2140, 1)
    p.sh("input", "keyevent", "KEYCODE_BACK")
    time.sleep(0.4)
    ref.tap(540, 1487)
    ref.tap(540, 1835)
    ref.tap(520, 2140, 0.3)
    ref.sh("input", "motionevent", "DOWN", 540, 845)
    time.sleep(4.1)
    ref.sh("input", "motionevent", "UP", 540, 845)
    center = 1268 + ref.dy
    for _ in range(85):
        im = snap(p)
        top = center - 742
        retry = im.getpixel((220, top + 1240))
        if (
            retry[1] > 180
            and retry[1] - retry[0] > 60
            and all(
                near(im.getpixel((x, top + 1075)), (21, 43, 58)) for x in (190, 870)
            )
        ):
            im.save(out / "release-ready-offer.png")
            ref.tap(540, 1905)
            time.sleep(0.5)
            assert qa.ReferenceInput(serial)._read_button()
            (out / "offer.json").write_text(
                json.dumps(
                    {
                        "package": pkg,
                        "debuggable": False,
                        "optional_demo_offer": True,
                        "declined_to_menu": True,
                        "impressions": 0,
                    }
                )
            )
            p.sh("am", "force-stop", pkg)
            return
        if all(
            near(im.getpixel((190, center - 522 + offset)), (21, 43, 58))
            for offset in (335, 579, 823)
        ):
            ref.tap(540, 1070)
        time.sleep(1.4)
    im.save(out / "release-offer-observation.png")
    raise RuntimeError("No ready offer observed in this release run")


if __name__ == "__main__":
    verify("127.0.0.1:5579")
