"""Generate a simulator app or a publisher-signable iOS Xcode project on macOS."""

import argparse
import json
import os
import platform
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / "tools/release"))
from publisher_config import validate_links
from prepare_headers import GODOT_COMMIT, prepare
from simulator_engine import supply

DEMO = {
    "app_id": "ca-app-pub-3940256099942544~1458002511",
    "banner": "ca-app-pub-3940256099942544/2435281174",
    "interstitial": "ca-app-pub-3940256099942544/4411468910",
    "rewarded": "ca-app-pub-3940256099942544/1712485313",
}


def inputs(cfg, mode):
    if not re.fullmatch(r"[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+", cfg.get("bundle_id", "")):
        raise ValueError("Supply your registered Apple bundle ID")
    if mode in ("sandbox", "distribution") and not re.fullmatch(
        r"[A-Z0-9]{10}", cfg.get("team_id", "")
    ):
        raise ValueError("Device export requires your Apple Team ID")
    if (
        type(cfg.get("build_number")) is not int
        or not 14 <= cfg["build_number"] <= 9999
    ):
        raise ValueError(
            "Choose a build number from 14 to 9999 above any existing 1.0.0 upload"
        )
    for key in ("enable_billing", "enable_ads", "uses_tracking"):
        if type(cfg.get(key)) is not bool:
            raise ValueError("Choose " + key)
    if cfg["uses_tracking"] and not cfg["enable_ads"]:
        raise ValueError("Tracking requires an enabled ads configuration")
    if cfg["uses_tracking"] and mode == "distribution":
        domains = cfg.get("tracking_domains", [])
        if not domains or not all(
            isinstance(x, str) and re.fullmatch(r"[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+", x)
            for x in domains
        ):
            raise ValueError(
                "Supply the tracking domains actually used by your publisher configuration"
            )
    links = (
        validate_links(cfg["privacy_url"], cfg["support_email"], cfg.get("support_url", ""))
        if mode == "distribution" or cfg.get("privacy_url")
        else {"privacy": "", "support": ""}
    )
    ids = cfg.get("admob", {}) if mode == "distribution" else DEMO
    if cfg["enable_ads"] and mode == "distribution":
        owner = ""
        for name in DEMO:
            match = re.fullmatch(
                r"(ca-app-pub-[0-9]{16})"
                + ("~" if name == "app_id" else "/")
                + r"[0-9]{10}",
                ids.get(name, ""),
            )
            if (
                not match
                or "3940256099942544" in ids[name]
                or (owner and match[1] != owner)
            ):
                raise ValueError("Invalid live iOS AdMob identifier: " + name)
            owner = match[1]
        if len({ids["banner"], ids["interstitial"], ids["rewarded"]}) != 3:
            raise ValueError("Use one iOS ad unit per format")
    return links, ids


def account_data_types(cloud_transactions):
    return ["UserID", "EmailAddress", "GameplayContent"] + (["PurchaseHistory"] if cloud_transactions else [])


def invoke(*args, **kwargs):
    return subprocess.run([str(a) for a in args], check=True, **kwargs)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--config", type=Path, default=Path.home() / ".config/volleywake/ios.json"
    )
    parser.add_argument(
        "--mode", choices=["simulator", "unsigned-device", "sandbox", "distribution"], default="simulator"
    )
    parser.add_argument(
        "--output",
        type=Path,
        help="New empty output directory for this generated project",
    )
    parser.add_argument("--project-only", action="store_true",
                        help="Prepare the project for a subsequent signed distribution archive")
    args = parser.parse_args()
    if args.project_only and args.mode != "distribution":
        parser.error("--project-only requires distribution mode")
    if platform.system() != "Darwin":
        parser.error("macOS and Xcode 26+ required")
    if not args.config.is_file():
        parser.error("Copy tools/ios/publisher.example.json to " + str(args.config))
    cfg = json.loads(args.config.read_text(encoding="utf-8-sig"))
    links, ids = inputs(cfg, args.mode)
    godot = os.getenv("GODOT_BIN", "godot")
    for command in (godot, "xcodebuild", "xcrun", "scons", "git", "bundle", "ruby"):
        if not shutil.which(command):
            parser.error("Missing tool: " + command)
    version = subprocess.check_output([godot, "--version"], text=True).strip()
    if not version.startswith("4.7.2.stable.official." + GODOT_COMMIT[:9]):
        parser.error("Use the official Godot 4.7.2 and its iOS export templates")
    for output in (
        subprocess.check_output(["xcodebuild", "-version"], text=True).split()[1],
        subprocess.check_output(
            ["xcrun", "--sdk", "iphoneos", "--show-sdk-version"], text=True
        ).strip(),
    ):
        if int(output.split(".")[0]) < 26:
            parser.error("Xcode and the iOS SDK must both be 26 or later")
    dest = (args.output or ROOT / "build/release/1.0.0-build14/ios" / args.mode).resolve()
    dest.mkdir(parents=True, exist_ok=True)
    if any(dest.iterdir()):
        parser.error(
            "Output must be empty. Supply a new --output path for the next build."
        )
    env = dict(
        os.environ,
        BUNDLE_GEMFILE=str(HERE / "Gemfile"),
        BUNDLE_FROZEN="true",
        BUNDLE_PATH=str(ROOT / "build/ios-cache/gems"),
    )
    invoke("bundle", "install", env=env)
    target = "release" if args.mode in ("distribution", "unsigned-device") else "debug"
    cache = ROOT / "build/ios-cache"
    device, sim = prepare(cache, target)
    with tempfile.TemporaryDirectory(prefix="volley-ios-") as scratch:
        stage = Path(scratch) / "project"
        stage.mkdir()
        zipped = Path(scratch) / "source.zip"
        invoke("git", "-C", ROOT, "archive", "--format=zip", "--output", zipped, "HEAD")
        with zipfile.ZipFile(zipped) as z:
            z.extractall(stage)
        project = stage / "project.godot"
        project.write_text(re.sub(r"(?m)^config/build_number=\d+$",
                                  "config/build_number="+str(cfg["build_number"]), project.read_text()))
        capture = os.environ.get("VOLLEY_REVIEW_CAPTURE")
        if args.mode == "simulator" and capture in ("1", "gallery"):
            if cfg["bundle_id"] != "com.gerigonder.arcade.verification":
                raise ValueError("Review capture requires the isolated Simulator bundle")
            driver = "gallery_driver.gd.in" if capture == "gallery" else "review_driver.gd.in"
            shutil.copyfile(HERE / "ci" / driver, stage / "scripts/review_driver.gd")
            with project.open("a") as output:
                output.write('\n[autoload]\nReviewDriver="*res://scripts/review_driver.gd"\n')
        preset = stage / "export_presets.cfg"
        text = preset.read_text()
        # Godot requires a nonempty team string even for project-only export. In
        # unsigned simulator projects this Xcode variable intentionally resolves to empty.
        team = cfg.get("team_id") or "$(VOLLEY_UNSIGNED_TEAM)"
        text = text.replace(
            'application/app_store_team_id=""',
            "application/app_store_team_id=" + json.dumps(team),
        )
        text = text.replace(
            'application/bundle_identifier=""',
            "application/bundle_identifier=" + json.dumps(cfg["bundle_id"]),
        )
        text = text.replace(
            'application/version="14"',
            'application/version="' + str(cfg["build_number"]) + '"',
        )
        preset.write_text(text)
        (stage / "resources/store/publisher_links.json").write_text(json.dumps(links))
        cmd = [
            sys.executable,
            stage / "tools/billing/ios/build_plugin.py",
            "--device-commands",
            device,
            "--simulator-commands",
            sim,
            "--target",
            target,
            "--destination",
            stage / "ios/plugins/VolleyStoreKit",
        ]
        if args.mode == "simulator" and cfg["enable_billing"]:
            cmd.append("--local-store")
        invoke(*cmd)
        invoke(godot, "--headless", "--path", stage, "--editor", "--import")
        project = dest / "VOLLEYWAKE.xcodeproj"
        invoke(
            godot, "--headless", "--path", stage, "--export-" + target, "iOS", project
        )
    if not (project / "project.pbxproj").is_file():
        raise RuntimeError("Godot did not generate the Xcode project")
    if args.mode == "simulator":
        supply(dest / "VOLLEYWAKE.xcframework")
    if not cfg.get("team_id"):
        # Godot inserts the required export value unquoted into OpenStep syntax.
        # Remove the export-only variable before loading the unsigned Xcode project.
        pbx = project / "project.pbxproj"
        value = pbx.read_text().replace('"$(VOLLEY_UNSIGNED_TEAM)"', '""')
        pbx.write_text(value.replace("$(VOLLEY_UNSIGNED_TEAM)", '""'))
    plists = [
        p
        for p in dest.rglob("*-Info.plist")
        if plistlib.loads(p.read_bytes()).get("CFBundlePackageType") == "APPL"
    ]
    if len(plists) != 1:
        raise RuntimeError("Expected one Godot application Info.plist")
    app_plist = plists[0]
    info = plistlib.loads(app_plist.read_bytes())
    info.update(
        CFBundleShortVersionString="1.0.0",
        CFBundleVersion=str(cfg["build_number"]),
        CFBundleLocalizations=["en", "tr"],
        UISupportedInterfaceOrientations=["UIInterfaceOrientationPortrait"],
        VolleyStoreEnvironment=(
            {
                "simulator": "xcode",
                "unsigned-device": "sandbox",
                "sandbox": "sandbox",
                "distribution": "distribution",
            }[args.mode]
            if cfg["enable_billing"]
            else "closed"
        ),
        VolleyCloudTransactionsEnabled=cfg.get("cloud_transactions", False),
        VolleySandboxCheckoutOnly=cfg.get("sandbox_checkout_only", True),
        VolleyAdsEnabled=cfg["enable_ads"],
        VolleyUsesTracking=cfg["uses_tracking"],
        GADDelayAppMeasurementInit=True,
    )
    info["UISupportedInterfaceOrientations~ipad"] = ["UIInterfaceOrientationPortrait"]
    info["UIRequiresFullScreen"] = True
    for key in (
        "NSCameraUsageDescription",
        "NSPhotoLibraryUsageDescription",
        "NSMicrophoneUsageDescription",
    ):
        info.pop(key, None)
    if not info.get("UILaunchStoryboardName"):
        raise RuntimeError("Godot launch storyboard missing")
    if cfg["enable_ads"]:
        info.update(
            GADApplicationIdentifier=ids["app_id"],
            VolleyBanner=ids["banner"],
            VolleyInterstitial=ids["interstitial"],
            VolleyRewarded=ids["rewarded"],
        )
        info["SKAdNetworkItems"] = [
            {"SKAdNetworkIdentifier": i}
            for i in json.loads((HERE / "skadnetworks.json").read_text())
        ]
    if cfg["uses_tracking"]:
        info["NSUserTrackingUsageDescription"] = (
            "Allow Google to use your device’s advertising identifier to measure ads across apps and websites."
        )
    else:
        info.pop("NSUserTrackingUsageDescription", None)
    app_plist.write_bytes(plistlib.dumps(info))
    generated = next(
        p
        for p in dest.rglob("PrivacyInfo.xcprivacy")
        if not any(
            s.endswith((".xcframework", ".framework", ".bundle")) for s in p.parts
        )
    )
    priv = plistlib.loads((HERE / "PrivacyInfo.xcprivacy").read_bytes())
    assert plistlib.loads(generated.read_bytes())["NSPrivacyAccessedAPITypes"] == priv[
        "NSPrivacyAccessedAPITypes"
    ] or {
        r["NSPrivacyAccessedAPIType"]: r["NSPrivacyAccessedAPITypeReasons"]
        for r in plistlib.loads(generated.read_bytes())["NSPrivacyAccessedAPITypes"]
    } == {
        r["NSPrivacyAccessedAPIType"]: r["NSPrivacyAccessedAPITypeReasons"]
        for r in priv["NSPrivacyAccessedAPITypes"]
    }
    if cfg["enable_ads"]:
        priv["NSPrivacyAccessedAPITypes"].append({
            "NSPrivacyAccessedAPIType": "NSPrivacyAccessedAPICategoryUserDefaults",
            "NSPrivacyAccessedAPITypeReasons": ["CA92.1"],
        })
    priv["NSPrivacyTracking"] = cfg["uses_tracking"]
    priv["NSPrivacyTrackingDomains"] = (
        cfg.get("tracking_domains", []) if cfg["uses_tracking"] else []
    )
    generated.write_bytes(plistlib.dumps(priv))
    shared = dest / "PublisherSources"
    shared.mkdir()
    shutil.copyfile(ROOT / "tools/billing/ios/VolleyAds.mm", shared / "VolleyAds.mm")
    if args.mode == "simulator" and capture == "gallery":
        from ci.store_gallery import instrument_test_ads
        instrument_test_ads(shared)
    shutil.copyfile(ROOT / "tools/account/VolleyAccount.swift", shared / "Runtime.swift")
    config_b64 = os.getenv("IOS_FIREBASE_CONFIG_B64", "")
    if args.mode == "distribution" and not config_b64:
        raise ValueError("Distribution requires the publisher Firebase iOS config and Sign in with Apple profile")
    if config_b64:
        import base64
        options = plistlib.loads(base64.b64decode(config_b64,validate=True))
        for kind in account_data_types(cfg.get("cloud_transactions", False)):
            priv["NSPrivacyCollectedDataTypes"].append({
                "NSPrivacyCollectedDataType": "NSPrivacyCollectedDataType"+kind,
                "NSPrivacyCollectedDataTypeLinked": True, "NSPrivacyCollectedDataTypeTracking": False,
                "NSPrivacyCollectedDataTypePurposes": ["NSPrivacyCollectedDataTypePurposeAppFunctionality"],
            })
        generated.write_bytes(plistlib.dumps(priv))
        if options.get("BUNDLE_ID") != cfg["bundle_id"] or not all(options.get(k) for k in ("PROJECT_ID","CLIENT_ID","REVERSED_CLIENT_ID","API_KEY","GOOGLE_APP_ID")):
            raise ValueError("Firebase iOS OAuth configuration must match the exact bundle")
        (shared / "GoogleService-Info.plist").write_bytes(plistlib.dumps(options))
        (shared / "Account.entitlements").write_bytes(plistlib.dumps({"com.apple.developer.applesignin":["Default"]}))
        info.setdefault("CFBundleURLTypes",[]).append({"CFBundleURLSchemes":[options["REVERSED_CLIENT_ID"]]})
        app_plist.write_bytes(plistlib.dumps(info))
    for lang in ("en", "tr"):
        folder = shared / (lang + ".lproj")
        folder.mkdir()
        text = (HERE / folder.name / "InfoPlist.strings").read_text()
        if cfg["uses_tracking"]:
            text += (HERE / folder.name / "Tracking.strings").read_text()
        (folder / "InfoPlist.strings").write_text(text)
    if args.mode == "simulator" and cfg["enable_billing"]:
        shutil.copyfile(HERE / "VolleyWake.storekit", shared / "VolleyWake.storekit")
    configured = invoke(
        "bundle",
        "exec",
        "ruby",
        HERE / "configure.rb",
        project,
        args.mode,
        shared,
        args.config.resolve(),
        env=env,
        stdout=subprocess.PIPE,
        text=True,
    )
    scheme = configured.stdout.strip().splitlines()[-1]
    if not (project / "xcshareddata/xcschemes" / (scheme + ".xcscheme")).is_file():
        raise RuntimeError("Shared scheme missing")
    (dest / "volley-scheme.txt").write_text(scheme + "\n")
    cmd = [
        "xcodebuild",
        "-project",
        str(project),
        "-scheme",
        scheme,
        "-derivedDataPath",
        str(dest / "DerivedData"),
    ]
    invoke(*cmd, "-resolvePackageDependencies")
    if args.project_only:
        print(project)
        return
    if args.mode == "simulator":
        invoke(
            *cmd,
            "-sdk",
            "iphonesimulator",
            "-destination",
            "generic/platform=iOS Simulator",
            "-configuration",
            "Debug",
            "CODE_SIGNING_ALLOWED=NO",
            "build",
        )
    else:
        device_cmd = [
            *cmd, "-sdk", "iphoneos", "-destination", "generic/platform=iOS",
            "-configuration", target.capitalize(), "CODE_SIGNING_ALLOWED=NO",
        ]
        if args.mode == "unsigned-device":
            # Keep symbols in the verification archive so the report can check the native linkage.
            invoke(*device_cmd, "STRIP_INSTALLED_PRODUCT=NO", "-archivePath",
                   dest / "VOLLEYWAKE.xcarchive", "archive")
        else:
            invoke(*device_cmd, "build")
    print(project)


if __name__ == "__main__":
    main()
