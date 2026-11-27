"""Drive the unmodified research APK on the temporary 16 KiB device using Android input."""

import json
import time
from collections import Counter
from pathlib import Path


def draft_visible(im):
    """Find the teal, gold and violet edges of the three separate choice cards."""
    for x in range(76, 93):
        counts = [0, 0, 0]
        for y in range(475, 960, 3):
            r, g, b = im.getpixel((x, y))[:3]
            if g > 152 and b > 118 and g > r + 30 and y < 646:
                counts[0] += 1
            if r > 150 and g > 108 and b < g * 0.9 and 630 < y < 805:
                counts[1] += 1
            if b > 142 and r > g + 9 and y > 790:
                counts[2] += 1
        if min(counts) >= 10:
            return True
    return False


def contact(im):
    # HUD and the central station are excluded. Sample colored enemy hull trim,
    # favoring populated 24px cells close to the station.
    cells = Counter()
    for y in range(303, 978, 4):
        for x in range(54, 668, 4):
            distance = (x - 360) ** 2 + (y - 640) ** 2
            if not 44**2 < distance < 307**2:
                continue
            r, g, b = im.getpixel((x, y))[:3]
            if r > 102 and r > g * 1.22 and (r > b * 1.12 or b > 116):
                cells[x // 24, y // 24] += 1
    if not cells:
        return 425, 410
    bx, by = max(
        cells,
        key=lambda xy: (
            cells[xy]
            - 0.015 * ((xy[0] * 24 - 360) ** 2 + (xy[1] * 24 - 640) ** 2) ** 0.5
        ),
    )
    return bx * 24 + 12, by * 24 + 12


def exercise_offline(
    shell, adb, serial, package, menu, frame, tap, png, output, profile
):
    data = json.loads(Path(profile).read_text(encoding="utf8"))
    if (
        data["cleared"] != 29
        or "multi_shot" not in data["modules"]
        or data["tuning"].get("pulse", 0) < 1
    ):
        raise ValueError("Expected the earned level-30 Tri-Pulse fixture")
    activity = package + "/com.godot.game.GodotAppLauncher"
    remote = "/data/local/tmp/volleywake-offline-qa.json"
    adb("-s", serial, "push", Path(profile).resolve(), remote)
    shell("chmod", "644", remote)
    shell("run-as", package, "mkdir", "-p", "files")
    shell("run-as", package, "cp", remote, "files/profile.json")
    shell("cmd", "connectivity", "airplane-mode", "enable")
    shell("svc", "wifi", "disable")
    if shell("settings", "get", "global", "airplane_mode_on").strip() != "1":
        raise RuntimeError("Private emulator did not enter airplane mode")
    # Dismiss the keyguard on the freshly booted disposable device, like the APK suite.
    shell("input", "keyevent", "KEYCODE_WAKEUP")
    shell("wm", "dismiss-keyguard")
    shell("am", "start", "-W", "-n", activity)
    try:
        _, cx, cy, _ = menu()
    except RuntimeError:
        (output / "offline-menu-failure.png").write_bytes(png(frame()))
        context = shell("dumpsys", "activity", "activities")
        relevant = [
            line.strip()
            for line in context.splitlines()
            if "mResumedActivity" in line or "topResumedActivity" in line
        ]
        raise RuntimeError(
            "Offline start did not show the battle button. " + " ".join(relevant)
        )

    tap(cx, cy)
    held = False
    im = frame()
    for _ in range(50):
        if draft_visible(im):
            break
        x, y = contact(im)
        shell("input", "motionevent", "MOVE" if held else "DOWN", x, y)
        held = True
        time.sleep(0.12)
        im = frame()
    if held:
        shell("input", "motionevent", "UP", 425, 410)
    (output / "offline-first-choice.png").write_bytes(png(im))
    if not draft_visible(im):
        raise RuntimeError("Offline combat did not reach the evolution draft")
    tap(265, 552)
    if draft_visible(frame()):
        raise RuntimeError("Offline evolution choice did not return to combat")
    shell("input", "motionevent", "DOWN", 361, 391)
    time.sleep(0.22)
    (output / "offline-evolved-volley.png").write_bytes(png(frame()))
    shell("input", "motionevent", "CANCEL", 361, 391)
    (output / "offline-cancel.png").write_bytes(png(frame()))
    shell("input", "keyevent", "KEYCODE_HOME")
    shell("am", "start", "-W", "-n", activity)
    (output / "offline-resume.png").write_bytes(png(frame()))
    shell("am", "force-stop", package)
    shell("am", "start", "-W", "-n", activity)
    reopened, _, _, _ = menu()
    (output / "offline-reopened.png").write_bytes(png(reopened))
    saved = json.loads(shell("run-as", package, "cat", "files/profile.json"))
    if saved["cleared"] != 29 or "multi_shot" not in saved["modules"]:
        raise RuntimeError("Equipped career state did not reopen offline")
    return {
        "level": 30,
        "airplane": True,
        "free_module": "multi_shot",
        "selected_recipe": "tri_pulse",
        "reopened": True,
        "os_cancel_sent": True,
    }
