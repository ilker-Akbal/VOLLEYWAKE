"""Exercise the shipping iOS ad bridge with Google test units on a fresh Simulator."""
import json
import os
import plistlib
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
sys.path.insert(0, str(ROOT / "tools/ios"))
from build import DEMO

BUNDLE = "com.gerigonder.arcade.adsqa"
TEMP = Path(os.environ["RUNNER_TEMP"])
WORK = TEMP / "volley-ads-qa"
REPORT = TEMP / "ads-qa-evidence"
PUBLISHER_APP = os.environ["IOS_UMP_QA_APP_ID"]
ENV = dict(os.environ, DEVELOPER_DIR="/Applications/Xcode_26.2.app/Contents/Developer",
           BUNDLE_GEMFILE=str(ROOT / "tools/ios/Gemfile"), BUNDLE_FROZEN="true",
           BUNDLE_PATH=str(TEMP / "ads-qa-gems"))


def command(args, timeout, optional=False):
    result = subprocess.run(args, cwd=WORK, env=ENV, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            text=True, errors="replace", timeout=timeout)
    if result.returncode:
        if args[0] == "xcodebuild":
            for line in result.stdout.splitlines():
                if "error:" in line or " failed:" in line:
                    print(line[:350], flush=True)
        if not optional:
            raise RuntimeError(f"{args[0]} {args[1]} exited {result.returncode}")
    return result


def sim(*args, timeout=25):
    return command(["xcrun", "simctl", *map(str, args)], timeout).stdout.strip()


def configuration():
    if not re.fullmatch(r"ca-app-pub-[0-9]{16}~[0-9]{10}", PUBLISHER_APP) or PUBLISHER_APP == DEMO["app_id"]:
        raise ValueError("A publisher app with a published UMP message is required")
    assert all(DEMO[k].startswith("ca-app-pub-3940256099942544/") for k in ("banner", "interstitial", "rewarded"))
    # The consent message belongs to the publisher app. All ad inventory is Google's demo inventory.
    return dict(CFBundleIdentifier=BUNDLE, CFBundlePackageType="APPL", CFBundleName="AdsQA",
                CFBundleExecutable="$(EXECUTABLE_NAME)", CFBundleShortVersionString="1.0", CFBundleVersion="1",
                GADApplicationIdentifier=PUBLISHER_APP, VolleyAdsEnabled=True, VolleyUsesTracking=False,
                VolleyBanner=DEMO["banner"], VolleyInterstitial=DEMO["interstitial"], VolleyRewarded=DEMO["rewarded"],
                UILaunchScreen={}, UIApplicationSceneManifest={"UIApplicationSupportsMultipleScenes": False,
                "UISceneConfigurations": {"UIWindowSceneSessionRoleApplication": [
                    {"UISceneConfigurationName": "Default", "UISceneDelegateClassName": "VWQAScene"}]}})


def main():
    WORK.mkdir()
    REPORT.mkdir()
    for f in ("Host.mm", "ConsentTests.swift"):
        shutil.copy2(HERE / f, WORK / f)
    shutil.copy2(ROOT / "tools/billing/ios/VolleyAds.mm", WORK)
    (WORK / "Info.plist").write_bytes(plistlib.dumps(configuration()))
    command(["bundle", "install"], 60)
    command(["bundle", "exec", "ruby", str(HERE / "project.rb")], 20)
    groups = json.loads(sim("list", "devices", "available", "-j"))["devices"]
    phone = next(d for key, devices in groups.items() if key.endswith(".iOS-26-2") for d in devices
                 if d["isAvailable"] and d["name"] == "iPhone 17 Pro")
    uid = phone["udid"]
    args = ["-quiet", "-project", "AdsQA.xcodeproj", "-scheme", "AdsQA", "-destination", "id=" + uid,
            "-derivedDataPath", "Derived", "-parallel-testing-enabled", "NO"]
    if phone["state"] != "Booted":
        sim("boot", uid)
    command(["xcodebuild", "build-for-testing", *args], 270)
    sim("bootstatus", uid, "-b", timeout=100)
    sim("install", uid, WORK / "Derived/Build/Products/Debug-iphonesimulator/AdsQA.app", timeout=80)
    marker = Path(sim("get_app_container", uid, BUNDLE, "data")) / "tmp/ads-qa.json"
    report = {"simulator": phone["name"], "runtime": "iOS 26.2", "test_ad_units": True, "results": {}}
    out = REPORT / "results.json"
    try:
        consent = command(["xcodebuild", "test-without-building", *args,
                           "-only-testing:AdConsentTests/ConsentTests/testEEAChoice"], 105, optional=True)
        # XCTest can reinstall the host, so resolve its current container again.
        marker = Path(sim("get_app_container", uid, BUNDLE, "data")) / "tmp/ads-qa.json"
        data = json.loads(marker.read_text()) if marker.is_file() else {}
        report["results"]["eea"] = {"passed": consent.returncode == 0 and data.get("ump_status") == 3
                                    and data.get("permitted") == 1, "events": data}
        for placement, expected in [("banner", "banner_visible"), ("inter", "inter_shown"), ("reward", "reward_earned")]:
            command(["xcrun","simctl","terminate",uid,BUNDLE], 12, optional=True)
            marker.unlink(missing_ok=True)
            sim("launch", uid, BUNDLE, "--" + placement)
            until = time.monotonic() + (75 if placement == "reward" else 35)
            data = {}
            while time.monotonic() < until:
                if marker.is_file():
                    data = json.loads(marker.read_text())
                if expected in data or any(k.endswith("failed") for k in data) or data.get("consent", 0) != 0:
                    break
                time.sleep(.3)
            report["results"][placement] = {"passed": expected in data and data.get("permitted") == 1, "events": data}
            out.write_text(json.dumps(report, indent=2))
    finally:
        out.write_text(json.dumps(report, indent=2))
        sim("shutdown", uid, timeout=35)
    print(json.dumps(report), flush=True)
    if not all(x["passed"] for x in report["results"].values()):
        raise RuntimeError("One or more real ad/consent callbacks were not verified")


if __name__ == "__main__":
    main()
