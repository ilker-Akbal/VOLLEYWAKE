"""Exercise OS locale selection and settings persistence on a disposable research APK."""

import json
from itertools import groupby


def check_languages(shell, package, menu, frame, tap, out):
    activity = package + "/com.godot.game.GodotAppLauncher"
    rows = []
    for system, initial in (("tr-TR", "tr"), ("en-US", "en"), ("de-DE", "en")):
        shell("pm", "clear", package)
        shell(
            "cmd",
            "locale",
            "set-app-locales",
            package,
            "--user",
            "0",
            "--locales",
            system,
        )
        current = shell("cmd", "locale", "get-app-locales", package, "--user", "0")
        if system not in current:
            raise RuntimeError("Android locale override failed: " + current)
        shell("am", "start", "-W", "-n", activity)
        image, _, _, _ = menu()
        image.save(out / ("locale-" + system + "-new.png"))
        tap(641, 65)
        image = frame()

        def right_button(y):
            return image.getpixel((615, y)) == (21, 43, 58) and image.getpixel(
                (99, y)
            ) != (21, 43, 58)

        buttons = []
        for active, ys in groupby(range(50, image.height - 50), key=right_button):
            span = list(ys)
            if active and len(span) > 35:
                buttons.append((span[0] + span[-1]) // 2)
        if len(buttons) < 4:
            image.save(out / "locale-settings-layout.png")
            raise RuntimeError("Language button missing: " + str(buttons))
        tap(570, buttons[-1])
        expected = "tr" if initial == "en" else "en"

        def stored():
            content = shell("run-as", package, "cat", "files/profile.json", check=False)
            return (
                json.loads(content).get("language") if content.startswith("{") else ""
            )

        if stored() != expected:
            image.save(out / "locale-settings-layout.png")
            raise RuntimeError(
                f"New {system} selected {stored()} after toggle; expected {expected}, rows {buttons}"
            )
        shell("am", "force-stop", package)
        shell("am", "start", "-W", "-n", activity)
        reopened, _, _, _ = menu()
        if stored() != expected:
            raise RuntimeError("Language did not persist")
        reopened.save(out / ("locale-" + system + "-reopened.png"))
        rows.append(
            {"system": system, "first": initial, "toggled_and_reopened": expected}
        )
    return rows
