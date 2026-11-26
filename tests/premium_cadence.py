"""Measure presentation of the actual research APK through its Android display settings."""

import json
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from android_qa import surface_intervals


def sample_quality(shell, tap, menu, frame, package):
    def home():
        shell("am", "force-stop", package)
        shell("am", "start", "-W", "-n", package + "/com.godot.game.GodotAppLauncher")
        return menu()

    def select(target):
        home()
        # Actual 720 x 1280 research APK, menu gear and Display options inside Settings.
        tap(641, 65)
        tap(360, 968)
        for _ in range(5):
            body = shell("run-as", package, "cat", "files/profile.json", check=False)
            if body.startswith("{") and json.loads(body).get("quality") == target:
                return
            tap(360, 590)
        raise RuntimeError("The display setting could not be verified from the private research profile")

    def located(x, y):
        red, green, blue = frame().getpixel((x, y))
        return green > 175 and green - red > 55 and blue > 135

    def screen(x, y, test):
        for _ in range(4):
            tap(x, y)
            if test():
                return
        raise RuntimeError("Unable to reach the requested view for timing")

    def presented():
        lines = shell("dumpsys", "SurfaceFlinger", "--list").splitlines()
        layer = next((ln for ln in lines if package in ln and "SurfaceView" in ln and "(BLAST)" in ln and "BBQ" not in ln), "")
        layer = layer.removeprefix("RequestedLayerState{").split(" parentId")[0].rstrip("}")
        if not layer or "'" in layer:
            return {"status": "SurfaceView unavailable"}
        quoted = "'" + layer + "'"
        time.sleep(.5)
        shell("dumpsys", "SurfaceFlinger", "--latency-clear", quoted)
        samples = []
        for _ in range(4):
            time.sleep(1)
            samples.append(shell("dumpsys", "SurfaceFlinger", "--latency", quoted))
        intervals = surface_intervals("\n".join(samples))
        if not intervals:
            return {"status": "Compositor timestamps unavailable"}
        return {"n": intervals["n"], "p50_ms": round(intervals["p50_ms"], 3),
                "p95_ms": round(intervals["p95_ms"], 3), "mean_fps": round(intervals["mean_fps"], 2)}

    rows = {}
    for quality in ("low", "standard", "high"):
        try:
            select(quality)
            _, cx, play_y, scale = home()
            screen(cx, play_y - 619 * scale, lambda: located(96, 320))
            store = presented()
            screen(360, 335, lambda: located(295, 320))
            screen(175, 490, lambda: not located(295, 320))
            costume = presented()
            rows[quality] = {"crystal_store": store, "active_inferno_hangar": costume}
            print(f"SurfaceFlinger {quality}: store {store}, active Inferno {costume}", flush=True)
        except (OSError, RuntimeError, ValueError) as failure:
            rows[quality] = {"status": str(failure)}
            print(f"SurfaceFlinger {quality}: {failure}", flush=True)
    return rows
