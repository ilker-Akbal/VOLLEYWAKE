"""Measure presentation of the actual research APK through its Android display settings."""

import json
from itertools import groupby
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from android_qa import surface_intervals


def sample_quality(shell, tap, menu, frame, package, *, qualities=("low", "standard", "high"), combat_only=False):
    def home():
        shell("am", "force-stop", package)
        shell("am", "start", "-W", "-n", package + "/com.godot.game.GodotAppLauncher")
        return menu()

    def button_centres():
        # Sample the unlabelled left padding of full-width buttons on the settings card.
        img = frame()
        rows = []
        for color, points in groupby(
            range(img.height), lambda y: img.getpixel((100, y))
        ):
            span = list(points)
            if color == (21, 43, 58) and len(span) >= 40:
                rows.append((span[0] + span[-1]) // 2)
        return rows

    def select(target):
        home()
        tap(641, 65)
        settings_rows = button_centres()
        if len(settings_rows) < 3:
            raise RuntimeError("Research display settings row unavailable")
        tap(360, settings_rows[-2])
        display_rows = button_centres()
        if len(display_rows) != 2:
            raise RuntimeError("Quality selector unavailable on the Display page")
        for _ in range(5):
            body = shell("run-as", package, "cat", "files/profile.json", check=False)
            if body.startswith("{") and json.loads(body).get("quality") == target:
                return
            tap(360, display_rows[0])
        raise RuntimeError(
            "Selected quality could not be verified from the private research profile"
        )

    def located(x, y):
        red, green, blue = frame().getpixel((x, y))
        return green > 175 and green - red > 55 and blue > 135

    def screen(x, y, test):
        for _ in range(4):
            tap(x, y)
            if test():
                return
        raise RuntimeError("Unable to reach the requested view for timing")

    def combat_visible():
        image = frame()
        # The uninterrupted teal hull bar is clipped/dimmed on draft and result overlays.
        for y in range(image.height // 8, image.height * 3 // 10, 2):
            run = 0
            for x in range(image.width // 15, image.width * 3 // 5, 5):
                red, green, blue = image.getpixel((x,y))
                run = run + 1 if green > 180 and green-red > 58 and blue > 140 else 0
                if run >= 30:
                    return True
        return False

    def presented(combat=False):
        lines = shell("dumpsys", "SurfaceFlinger", "--list").splitlines()
        layer = next(
            (
                ln
                for ln in lines
                if package in ln
                and "SurfaceView" in ln
                and "(BLAST)" in ln
                and "BBQ" not in ln
            ),
            "",
        )
        layer = (
            layer.removeprefix("RequestedLayerState{").split(" parentId")[0].rstrip("}")
        )
        if not layer or "'" in layer:
            return {"status": "SurfaceView unavailable"}
        quoted = "'" + layer + "'"
        time.sleep(0.5)
        shell("dumpsys", "SurfaceFlinger", "--latency-clear", quoted)
        samples = []
        for _ in range(18 if combat else 4):
            if combat:
                if not combat_visible():
                    shell("input","motionevent","UP",510,725)
                    tap(360,545)
                    continue
                # Real Android touch events keep the active weapons firing during each sampled window.
                shell("input","motionevent","DOWN",510,725)
                shell("input","motionevent","MOVE",370 + (len(samples) % 3)*55,820)
                shell("dumpsys","SurfaceFlinger","--latency-clear",quoted)
            time.sleep(1)
            values = shell("dumpsys","SurfaceFlinger","--latency",quoted)
            if combat: shell("input","motionevent","UP",510,725)
            if not combat or combat_visible():
                samples.append(values)
                if len(samples)==4:
                    break
        # Analyze separate combat windows independently so draft dwell between windows
        # cannot masquerade as a compositor stall.
        if combat:
            groups = [surface_intervals(sample) for sample in samples]
            groups = [g for g in groups if g]
            if len(groups)<2:
                return {"status":"Insufficient active battle windows"}
            count = sum(g["n"] for g in groups)
            return {"n":count,"windows":len(groups),"p50_ms":round(max(g["p50_ms"] for g in groups),2),
                    "p95_ms":round(max(g["p95_ms"] for g in groups),2),
                    "mean_fps":round(count/sum(g["n"]/g["mean_fps"] for g in groups),2)}
        intervals = surface_intervals("\n".join(samples))
        if not intervals:
            return {"status": "Compositor timestamps unavailable"}
        return {
            "n": intervals["n"],
            "p50_ms": round(intervals["p50_ms"], 3),
            "p95_ms": round(intervals["p95_ms"], 3),
            "mean_fps": round(intervals["mean_fps"], 2),
        }

    rows = {}
    for quality in qualities:
        try:
            select(quality)
            sample = {}
            if not combat_only:
                _, cx, play_y, scale = home()
                screen(cx + 118 * scale, play_y + 435 * scale, lambda: located(96, 320))
                sample["crystal_store"] = presented()
                screen(360, 335, lambda: located(295, 320))
                screen(175, 490, lambda: not located(295, 320))
                sample["active_inferno_hangar"] = presented()
            _, cx, play_y, _ = home()
            tap(cx, play_y)
            sample["station_combat"] = presented(combat=True)
            rows[quality] = sample
            print(f"SurfaceFlinger {quality}: {sample}", flush=True)
        except (OSError, RuntimeError, ValueError) as failure:
            rows[quality] = {"status": str(failure)}
            print(f"SurfaceFlinger {quality}: {failure}", flush=True)
    return rows
