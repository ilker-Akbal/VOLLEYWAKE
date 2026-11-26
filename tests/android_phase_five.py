"""Real Android integration on a disposable API 36 AVD. Interaction is restricted to the demo APK."""
import argparse
import json
import re
import statistics
import time
import xml.etree.ElementTree as ET
from itertools import pairwise

import android_phase_four as device
from android_phase_four import PKG, ROOT

OUT = ROOT / "build/phase-5/qa/android-e2e"
device.OUT = OUT


def wait_event(p, name, seconds, previous=0):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        if events(p).count(name) > previous:
            return True
        time.sleep(1)
    return False


def events(p):
    log = p.sh("logcat", "-d", "-s", "godot:I", "Godot:I")
    return [m.group(1) for m in re.finditer(r"GERI_ADTEST (\w+) -?\d+", log)]


def summary(p):
    # Select only diagnostic lines; omit SDK test device identifiers and network payloads.
    log = p.sh("logcat", "-d", "-v", "brief")
    lines = []
    for line in log.splitlines():
        if "GERI_ADTEST " in line:
            lines.append(line[line.index("GERI_ADTEST ") :])
        elif (
            "godot" in line.lower()
            and ("SCRIPT ERROR" in line or "Failed to register" in line)
            or "Publisher misconfiguration" in line
            or "Error gathering consent" in line
            or "Failed to read publisher" in line
            or "FATAL EXCEPTION" in line
        ):
            lines.append(re.sub(r"[a-fA-F0-9]{24,}", "[redacted]", line[:400]))
    (OUT / "sdk-observations.txt").write_text("\n".join(lines), encoding="utf8")
    return lines


def install(p, variant):
    apk = ROOT / f"build/phase-5/android/GeriGonder-{variant}-debug.apk"
    assert b"Success" in p.adb("install", "-r", apk)
    assert "versionName=0.5.0" in p.sh("dumpsys", "package", PKG)


def close_native(p):
    p.sh("input", "keyevent", "KEYCODE_BACK")
    time.sleep(1)
    if (
        "GodotApp"
        in p.sh("dumpsys", "activity", "activities")
        .split("topResumedActivity=")[-1]
        .splitlines()[0]
    ):
        return
    tree = p.sh("uiautomator", "dump", "/dev/tty", optional=True)
    if "<?xml" not in tree or "</hierarchy>" not in tree:
        return
    root = ET.fromstring(tree[tree.index("<?xml") : tree.index("</hierarchy>") + 12])
    for node in root.iter("node"):
        name = " ".join(
            node.get(k, "").lower() for k in ("text", "content-desc", "resource-id")
        ).strip()
        if not (
            name in ("close", "close ad", "skip", "skip ad", "lose reward", "leave")
            or "close-button" in name
            or "dismiss-button" in name
        ):
            continue
        bounds = [int(v) for v in re.findall(r"\d+", node.get("bounds", ""))]
        if len(bounds) == 4:
            p.tap((bounds[0] + bounds[2]) // 2, (bounds[1] + bounds[3]) // 2)
            return


def enable_journal(p):
    p.tap(954, 280)
    p.snap("adtest-settings")
    p.tap(540, 1740)
    p.sh("input", "keyevent", "KEYCODE_BACK")
    time.sleep(0.4)
    files = p.sh("run-as", PKG, "ls", "files/ad-ux", optional=True).splitlines()
    return any(re.fullmatch(r"adtest-[a-f0-9]+\.csv", name) for name in files)


def frames(p):
    layers = p.sh("dumpsys", "SurfaceFlinger", "--list").splitlines()
    layer = next(
        (
            s
            for s in layers
            if "SurfaceView" in s and PKG in s and "(BLAST)" in s and "BBQ" not in s
        ),
        None,
    )
    if not layer:
        return None
    layer = layer.removeprefix("RequestedLayerState{").split(" parentId")[0].rstrip("}")
    output = p.sh("dumpsys", "SurfaceFlinger", "--latency", "'" + layer + "'")
    timestamps = sorted(
        {
            int(m[1])
            for l in output.splitlines()
            if (m := re.fullmatch(r"\d+\s+(\d+)\s+\d+", l.strip()))
            and 0 < int(m[1]) < 2**62
        }
    )
    intervals = sorted(
        (end - start) / 1e6
        for start, end in pairwise(timestamps)
        if end > start
    )
    if not intervals:
        return None
    return {
        "n": len(intervals),
        "p95_ms": round(intervals[int((len(intervals) - 1) * 0.95)], 2),
        "mean_fps": round(1000 / statistics.mean(intervals), 2),
    }


def memory(p):
    dump = p.sh("dumpsys", "meminfo", PKG)
    match = re.search(r"TOTAL PSS:\s*([\d,]+)", dump)
    assert match, dump[-600:]
    return int(match[1].replace(",", ""))


def startup(p):
    times, pss = [], []
    for _ in range(3):
        p.sh("am", "force-stop", PKG)
        boot = p.launch()
        times.append(int(re.search(r"TotalTime:\s*(\d+)", boot)[1]))
        pss.append(memory(p))
    return {
        "am_total_ms": times,
        "menu_pss_kib": pss,
        "menu_median_kib": statistics.median(pss),
    }


def persist(data):
    (OUT / "results.json").write_text(
        json.dumps(data, indent=2, ensure_ascii=False), encoding="utf8"
    )


def tutorial(p):
    p.tap(520, 2140, 0.16)
    p.sh("input", "motionevent", "DOWN", 540, 845)
    time.sleep(2.15)
    p.sh("input", "motionevent", "MOVE", 822, 975)
    time.sleep(0.24)
    p.sh("input", "motionevent", "UP", 822, 975)
    p.expect(lambda s: s.get("trained") is True, "phase4-tutorial")
    return p.finish_active(0)


def natural_result(p):
    old = p.profile().get("runs", 0)
    p.tap(520, 2140, 0.16)
    p.sh("input", "motionevent", "DOWN", 540, 845)
    time.sleep(4.1)
    combat = memory(p)
    early = frames(p)
    p.sh("input", "motionevent", "UP", 540, 845)
    time.sleep(7)
    later = frames(p)
    data = p.expect(lambda s: s.get("runs", 0) > old, "natural-result", 150)
    assert data["receipt"]["natural"] and data["receipt"]["base"] > 0, data["receipt"]
    return combat, data, {"opening": early, "later": later}


def run(p):
    result = {
        "source": "automated AVD, no human play or revenue",
        "api": p.sh("getprop", "ro.build.version.sdk"),
        "abi": p.sh("getprop", "ro.product.cpu.abi"),
    }
    p.install(4)
    old = tutorial(p)
    p.sh("am", "force-stop", PKG)
    install(p, "adfree")
    result["adfree"] = startup(p)
    saved = p.profile()
    for key in (
        "crystals",
        "runs",
        "owned",
        "selected",
        "achieved",
        "trained",
        "best",
        "records",
    ):
        assert saved[key] == old[key], key
    result["upgrade"] = {
        "old_wallet": old["crystals"],
        "migrated_wallet": saved["crystals"],
        "runs": saved["runs"],
    }
    result["adfree"]["combat_pss_kib"], _, result["adfree"]["frames"] = natural_result(
        p
    )
    p.tap(539, 1835)
    result["offline_adfree_play"] = True
    persist(result)
    p.sh("am", "force-stop", PKG)
    install(p, "adtest")
    p.sh("logcat", "-c")
    result["adtest_offline"] = startup(p)
    p.snap("adtest-offline-menu")
    result["offline_adtest_launch"] = bool(p.sh("pidof", PKG))
    (
        result["adtest_offline"]["combat_pss_kib"],
        offline_normal,
        result["adtest_offline"]["frames"],
    ) = natural_result(p)
    result["adtest_offline"]["normal_base"] = offline_normal["receipt"]["base"]
    result["adtest_offline"]["no_automatic_show"] = "ad_shown" not in events(p)
    p.sh("am", "force-stop", PKG)
    p.sh("cmd", "connectivity", "airplane-mode", "disable")
    p.sh("svc", "wifi", "enable")
    p.sh("svc", "data", "enable")
    for _ in range(30):
        network = p.sh("dumpsys", "connectivity")
        if re.search(r"Active default network:\s*\d", network, re.IGNORECASE):
            break
        time.sleep(1)
    result["default_network"] = bool(
        re.search(r"Active default network:\s*\d", network, re.IGNORECASE)
    )
    p.sh("logcat", "-c")
    result["adtest"] = startup(p)
    p.snap("adtest-online-menu")
    persist(result)
    result["journal_enabled"] = enable_journal(p)
    (
        result["adtest"]["combat_pss_kib"],
        normal,
        result["adtest"]["frames"],
    ) = natural_result(p)
    result["normal_result"] = {
        "wallet": normal["crystals"],
        "base": normal["receipt"]["base"],
        "runs": normal["runs"],
    }
    available = wait_event(p, "reward_offer_available", 45)
    p.snap("adtest-result")
    result["offer_available"] = available
    result["events"] = events(p)
    result["sdk_diagnostics"] = summary(p)
    persist(result)
    if available:
        # Decline the ready offer via the ordinary menu before testing a fresh offer.
        declined = normal["crystals"]
        count = events(p).count("reward_offer_available")
        p.tap(540, 1905)
        result["decline_preserved"] = p.profile()[
            "crystals"
        ] == declined and "ad_shown" not in events(p)
        _, normal, _ = natural_result(p)
        assert wait_event(p, "reward_offer_available", 40, count)
        result["normal_result"] = {
            "wallet": normal["crystals"],
            "base": normal["receipt"]["base"],
            "runs": normal["runs"],
        }
        # Reference viewport 1080x2400. The optional button is centered in the expanded result card.
        selected_at = time.monotonic()
        p.tap(540, 1630)
        result["ad_shown"] = wait_event(p, "ad_shown", 15)
        p.snap("demo-fullscreen")
        result["reward_callback"] = wait_event(p, "reward_earned", 90)
        result["earned_before_dismiss"] = p.profile().get("crystals")
        # System back dismisses closable demo creatives without touching ad content.
        close_native(p)
        result["ad_closed"] = wait_event(p, "ad_closed", 8)
        if not result["ad_closed"]:
            p.snap("demo-close-control")
        if result["ad_closed"]:
            result["adtest"]["post_close_pss_kib"] = memory(p)
            p.snap("credited-result")
        result["commits"] = events(p).count("reward_committed")
        p.sh("am", "force-stop", PKG)
        p.launch()
        result["relaunch_wallet"] = p.profile()["crystals"]
        result["exactly_once"] = (
            result["relaunch_wallet"]
            == normal["crystals"] + min(normal["receipt"]["base"], 4)
            and result["commits"] == 1
        )
        persist(result)
        assert (
            result["exactly_once"]
            and result["ad_shown"]
            and result["ad_closed"]
            and result["decline_preserved"]
        ), result
        while time.monotonic() - selected_at < 122:
            time.sleep(2)
        count = events(p).count("reward_offer_available")
        _, early, _ = natural_result(p)
        assert wait_event(p, "reward_offer_available", 40, count)
        prior_shown = events(p).count("ad_shown")
        prior_closed = events(p).count("ad_closed")
        p.tap(540, 1630, 0.1)
        assert wait_event(p, "ad_shown", 12, prior_shown)
        close_native(p)
        if not wait_event(p, "ad_closed", 3, prior_closed):
            p.snap("early-close-prompt")
            close_native(p)
        early_closed = wait_event(p, "ad_closed", 6, prior_closed)
        result["early_close"] = {
            "closed_on_first_back": early_closed,
            "normal_wallet": early["crystals"],
            "wallet": p.profile()["crystals"],
        }
        if not early_closed:
            wait_event(p, "reward_earned", 25, 1)
            close_native(p)
        if wait_event(p, "ad_closed", 8, prior_closed):
            result["adtest"]["after_second_cycle_pss_kib"] = memory(p)
    else:
        p.tap(539, 1835)
        p.snap("continued-after-unavailable")
        p.tap(520, 2140)
        result["continued_without_ad"] = (
            p.finish_active(normal["runs"])["runs"] == normal["runs"] + 1
        )
    result["events"] = events(p)
    logs = p.sh("run-as", PKG, "ls", "files/ad-ux", optional=True).splitlines()
    for name in logs:
        if re.fullmatch(r"adtest-[a-f0-9]+\.csv", name):
            (OUT / "ad-ux.csv").write_bytes(
                p.adb("exec-out", "run-as", PKG, "cat", "files/ad-ux/" + name)
            )
    result["sdk_diagnostics"] = summary(p)
    persist(result)
    print(json.dumps(result, ensure_ascii=True))
    if not available:
        raise RuntimeError("The game continued, but the Google demo was unavailable. See the saved SDK observations.")


def lifecycle(p):
    p.install(4)
    tutorial(p)
    p.sh("am", "force-stop", PKG)
    install(p, "adtest")
    p.sh("cmd", "connectivity", "airplane-mode", "disable")
    p.sh("svc", "wifi", "enable")
    p.sh("svc", "data", "enable")
    time.sleep(4)
    p.sh("logcat", "-c")
    p.launch()
    _, initial, _ = natural_result(p)
    assert wait_event(p, "reward_offer_available", 45)
    p.tap(540, 1630, 0.1)
    assert wait_event(p, "ad_shown", 8)
    reserved_at = time.monotonic()
    assert "reward_earned" not in events(p)
    p.sh("am", "force-stop", PKG)
    p.launch()
    after = p.profile()
    assert after["crystals"] == initial["crystals"] and not any(
        r.get("paid") for r in after["ad_transactions"].values()
    )
    result = {
        "process_killed_before_callback": True,
        "normal_wallet": initial["crystals"],
        "relaunch_wallet": after["crystals"],
        "reserved_pending": len(after["ad_transactions"]),
        "page_bytes": int(p.sh("getconf", "PAGE_SIZE")),
    }
    while time.monotonic() - reserved_at < 122:
        time.sleep(2)
    offers = events(p).count("reward_offer_available")
    shows = events(p).count("ad_shown")
    _, current, _ = natural_result(p)
    assert wait_event(p, "reward_offer_available", 45, offers)
    p.tap(540, 1630, 0.1)
    assert wait_event(p, "ad_shown", 10, shows)
    p.sh("input", "keyevent", "KEYCODE_BACK")
    time.sleep(1)
    result["closed_on_early_back"] = "ad_closed" in events(p)
    result["wallet_after_early_back"] = p.profile()["crystals"]
    result["base_wallet_second"] = current["crystals"]
    if not result["closed_on_early_back"]:
        wait_event(p, "reward_earned", 35)
        close_native(p)
    assert wait_event(p, "ad_closed", 12)
    result["wallet_after_close"] = p.profile()["crystals"]
    result["post_close_pss_kib"] = memory(p)
    result["events"] = events(p)
    assert result["wallet_after_close"] == current["crystals"] + 4 * result[
        "events"
    ].count("reward_committed")
    p.snap("returned-result")
    (OUT / "lifecycle.json").write_text(json.dumps(result, indent=2), encoding="utf8")
    print(json.dumps(result))


def performance(p):
    p.install(4)
    tutorial(p)
    p.sh("cmd", "connectivity", "airplane-mode", "disable")
    p.sh("svc", "wifi", "enable")
    p.sh("svc", "data", "enable")
    rows = {}
    for variant in ("adfree", "adtest"):
        p.sh("am", "force-stop", PKG)
        install(p, variant)
        rows[variant] = {"online": startup(p)}
        for mode in ("classic", "prism_storm"):
            p.sh("am", "force-stop", PKG)
            p.launch()
            old_runs = p.profile()["runs"]
            if mode == "classic":
                p.tap(540, 2140, 0.1)
            else:
                p.tap(290, 1940)
                # Prism Storm is the fourth tile. The screenshot records the selected course.
                p.tap(755, 811)
                p.snap(variant + "-course")
                p.tap(540, 1824, 0.1)
            p.sh("input", "motionevent", "DOWN", 540, 845)
            samples = []
            for index in range(3):
                time.sleep(2.4)
                perf = frames(p)
                if not perf:
                    raise RuntimeError(
                        "SurfaceFlinger did not return presentation timestamps."
                    )
                samples.append(perf)
                if index == 1:
                    p.snap(variant + "-" + mode + "-combat")
            p.sh("input", "motionevent", "UP", 540, 845)
            assert p.profile()["runs"] == old_runs, "The measured run ended early"
            rows[variant][mode] = {"windows": samples, "pss_kib": memory(p)}
            # Keep each sample independent. The HUD captures document the active course.
            p.sh("am", "force-stop", PKG)
            (OUT / "combat-performance.json").write_text(
                json.dumps(rows, indent=2), encoding="utf8"
            )
        p.sh("am", "force-stop", PKG)
        p.launch()
        loops = []
        for _ in range(3):
            before = p.profile()
            start = time.monotonic()
            p.tap(520, 2140, 0.1)
            after = p.finish_active(before["runs"])
            wall = time.monotonic() - start
            loops.append(
                {
                    "wall_seconds": round(wall, 2),
                    "base": after["receipt"]["base"],
                    "wallet_change": after["crystals"] - before["crystals"],
                }
            )
        rows[variant]["short_exit_wall_samples"] = loops
    (OUT / "combat-performance.json").write_text(
        json.dumps(rows, indent=2), encoding="utf8"
    )
    print(json.dumps(rows))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--avd", default="Pixel_8")
    parser.add_argument("--case", choices=("ads", "perf", "lifecycle"), default="ads")
    parser.add_argument("--port", type=int, default=5582)
    args = parser.parse_args()
    if args.case == "lifecycle":
        OUT = OUT / "lifecycle"
        device.OUT = OUT
    OUT.mkdir(parents=True, exist_ok=True)
    with device.avd(args.avd, args.port) as phone:
        try:
            if args.case == "perf":
                performance(phone)
            elif args.case == "lifecycle":
                lifecycle(phone)
            else:
                run(phone)
        finally:
            if args.case == "ads":
                summary(phone)
