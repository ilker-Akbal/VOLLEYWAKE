"""Time read-only PSS samples from actual demo callbacks on the dedicated QA AVD."""

import argparse
import json
import re
import subprocess
import threading
import time
from concurrent.futures import ThreadPoolExecutor
import android_phase_four as device
import android_phase_five as ads
import android_phase_six as qa


def main(serial):
    p = device.Probe(serial)
    assert p.sh("getprop", "ro.boot.qemu.avd_name") == "GeriGonder_P6_4k"
    package = p.sh("dumpsys", "package", device.PKG)
    assert "versionName=0.6.0" in package and "DEBUGGABLE" in package
    out = device.ROOT / "build/phase-6/qa/native-stages"
    out.mkdir(parents=True, exist_ok=True)
    ads.OUT = device.OUT = out
    qa.network(p, True)
    p.sh("logcat", "-c")
    data = {"page_size": int(p.sh("getconf", "PAGE_SIZE")), "stages": []}

    def save():
        (out / "results.json").write_text(json.dumps(data, indent=2))

    data["cold_menu"] = ads.startup(p)
    old = p.profile()
    assert not any(tx["paid"] for tx in old["ad_transactions"].values()), (
        "Use a QA profile without prior paid impressions"
    )
    ref = qa.ReferenceInput(serial)
    ref.calibrate()
    data["menu_before_eligibility"] = ads.events(p)
    assert "sdk_initialized" not in data["menu_before_eligibility"]
    save()
    start = time.monotonic()
    lock = threading.Lock()

    def record(name, seen):
        t = time.monotonic()
        value = qa.population(p)
        with lock:
            data["stages"].append(
                dict(
                    value,
                    event=name,
                    observed_s=round(seen - start, 3),
                    read_started_s=round(t - start, 3),
                    read_finished_s=round(time.monotonic() - start, 3),
                )
            )

    with ThreadPoolExecutor(max_workers=3) as pool:
        proc = subprocess.Popen(
            [device.ADB, "-s", serial, "logcat", "-v", "brief"],
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
        )

        def listen():
            for line in proc.stdout:
                m = re.search(rb"GERI_ADTEST (\w+)", line)
                if m:
                    pool.submit(record, m[1].decode(), time.monotonic())

        thread = threading.Thread(target=listen, daemon=True)
        thread.start()
        try:
            _, normal, _ = qa.natural(ref)
            assert ads.wait_event(p, "reward_offer_available", 45)
            wallet = normal["crystals"]
            ref.tap(540, 1630)
            assert ads.wait_event(p, "ad_shown", 15)
            p.sh("input", "keyevent", "KEYCODE_BACK")
            time.sleep(0.5)
            if "ad_closed" not in ads.events(p) and "reward_earned" not in ads.events(
                p
            ):
                data["native_early_control"] = (
                    qa.choose(
                        p,
                        [
                            "close ad",
                            "skip ad",
                            "lose reward",
                            "close",
                            "skip",
                            "leave",
                        ],
                    )
                    or None
                )
            data["early_closed_before_earned"] = "ad_closed" in ads.events(
                p
            ) and "reward_earned" not in ads.events(p)
            if "ad_closed" not in ads.events(p):
                qa.network(p, False)
                data["network_lost_during_fullscreen"] = True
                ads.wait_event(p, "reward_earned", 65)
                ads.close_native(p)
            assert ads.wait_event(p, "ad_closed", 15)
            time.sleep(2)
            data["events"] = ads.events(p)
            data["wallet_before"] = wallet
            data["wallet_after"] = p.profile()["crystals"]
            assert data["wallet_after"] - wallet == min(
                normal["receipt"]["base"], 4
            ) * data["events"].count("reward_committed")
            p.snap("after-demo")
        finally:
            proc.terminate()
            proc.wait(timeout=6)
            thread.join(timeout=4)
    data["stages"].sort(key=lambda row: row["observed_s"])
    data["app_crash"] = device.PKG in p.sh("logcat", "-b", "crash", "-d")
    save()
    print(data["events"], flush=True)


if __name__ == "__main__":
    arg = argparse.ArgumentParser()
    arg.add_argument("--serial", default="127.0.0.1:5577")
    main(arg.parse_args().serial)
