"""Build and inspect the two credential-free arm64 products on a macOS runner."""

import hashlib
import json
import os
import plistlib
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
BUILD_NUMBER = 17


def output(*args):
    return subprocess.check_output(args, text=True)


def inspect_app(folder, mode):
    sdk = "iphonesimulator" if mode == "simulator" else "iphoneos"
    if mode == "simulator":
        products = folder / "DerivedData/Build/Products/Debug-iphonesimulator"
    else:
        products = folder / "VOLLEYWAKE.xcarchive/Products/Applications"
    apps = list(products.glob("*.app"))
    if len(apps) != 1:
        raise ValueError("Expected exactly one Xcode application for " + sdk)
    app = apps[0]
    info = plistlib.loads((app / "Info.plist").read_bytes())
    expected = {"MinimumOSVersion": "16.0", "CFBundleShortVersionString": "1.0.0",
                "CFBundleVersion": str(BUILD_NUMBER), "VolleyAdsEnabled": True,
                "VolleyStoreEnvironment": "xcode" if mode == "simulator" else "sandbox"}
    if any(info.get(k) != v for k, v in expected.items()):
        raise ValueError("Unexpected product configuration: " + repr({k: info.get(k) for k in expected}))
    if not info["DTSDKName"].startswith(sdk) or (app / "embedded.mobileprovision").exists():
        raise ValueError("Unexpected SDK or embedded signing profile")
    if not all((app / (lang + ".lproj") / "InfoPlist.strings").is_file() for lang in ("en", "tr")):
        raise ValueError("Missing localized application resources")
    binary = app / info["CFBundleExecutable"]
    platform = "IOSSIMULATOR" if mode == "simulator" else "IOS"
    metadata = output("xcrun", "vtool", "-show-build", binary)
    if not any(line.split() == ["platform", platform] for line in metadata.splitlines()):
        raise ValueError("Wrong Mach-O build platform for " + sdk)
    if output("xcrun", "lipo", "-archs", binary).strip() != "arm64":
        raise ValueError("Expected arm64 application executable")
    binaries = [binary, *app.glob("*.debug.dylib")]
    symbols = "".join(output("xcrun", "nm", "-arch", "arm64", b) for b in binaries)
    libraries = "".join(output("xcrun", "otool", "-L", b) for b in binaries)
    for symbol in ("_vw_store_start", "_vw_ads_command", "_vw_account_command", "GIDSignIn", "FirebaseAuth", "GADMobileAds", "UMPConsentInformation"):
        if symbol not in symbols:
            raise ValueError("Missing linked symbol: " + symbol)
    if "StoreKit.framework" not in libraries:
        raise ValueError("StoreKit has not been linked")
    return {"sdk": info["DTSDKName"], "platform": platform, "arch": "arm64",
            "minimum_ios": info["MinimumOSVersion"], "version": info["CFBundleShortVersionString"],
            "build": info["CFBundleVersion"], "locales": ["en", "tr"],
            "linked": ["StoreKit", "GoogleMobileAds", "UserMessagingPlatform","FirebaseAuth","GoogleSignIn"],
            "executable_sha256": hashlib.sha256(binary.read_bytes()).hexdigest()}


def test_storekit(dest):
    project = next(dest.glob("*.xcodeproj"))
    derived = dest / "DerivedData"
    app = next((derived / "Build/Products/Debug-iphonesimulator").glob("*.app"))
    executable = plistlib.loads((app / "Info.plist").read_bytes())["CFBundleExecutable"]
    inputs = project.parent / "StoreTests"
    inputs.mkdir(exist_ok=True)
    shutil.copy2(ROOT / "tools/ios/ci/StoreLifecycleTests.swift", inputs)
    shutil.copy2(ROOT / "tools/ios/VolleyWake.storekit", inputs)
    subprocess.run(["bundle","exec","ruby",ROOT/"tools/ios/ci/store_tests.rb",project,app.name,executable],
                   env={**os.environ,"BUNDLE_GEMFILE":str(ROOT/"tools/ios/Gemfile"),
                        "BUNDLE_PATH":str(ROOT/"build/ios-cache/gems"),"BUNDLE_FROZEN":"true"}, check=True)
    groups = json.loads(output("xcrun","simctl","list","devices","available","-j"))["devices"]
    phones = [dev for runtime,devices in groups.items() if ".iOS-" in runtime
              for dev in devices if dev.get("isAvailable") and "iPhone" in dev["name"]]
    if not phones:
        raise RuntimeError("The standard runner has no available iPhone simulator")
    phone = phones[0]
    subprocess.run(["xcodebuild","test","-project",project,"-scheme","VolleyStoreTests",
                    "-destination","id="+phone["udid"],"-derivedDataPath",derived,
                    "-parallel-testing-enabled","NO","-disableAutomaticPackageResolution",
                    "-only-testing:VolleyStoreTests/StoreLifecycleTests"], check=True)
    return {"simulator":phone["name"],"environment":"Xcode","purchase_restore_refund":"passed"}


def main():
    temp = Path(os.environ["RUNNER_TEMP"])
    reports = temp / "ios-verify-evidence"
    reports.mkdir(exist_ok=True)
    cfg = json.loads((ROOT / "tools/ios/publisher.example.json").read_text())
    cfg.update(bundle_id="com.gerigonder.arcade.verification", team_id="",
               enable_ads=True, enable_billing=True, uses_tracking=False, build_number=BUILD_NUMBER)
    config_path = temp / "unsigned-ios.json"
    config_path.write_text(json.dumps(cfg))
    report = {"source": output("git", "rev-parse", "HEAD").strip(),
              "xcode": output("xcodebuild", "-version").strip(), "products": {}}
    for mode in ("unsigned-device", "simulator"):
        dest = temp / ("volley-" + mode)
        try:
            # Stream build failures to the run and keep a bounded artifact for diagnosis.
            with (reports / (mode + ".log")).open("w", encoding="utf-8") as log:
                cmd = ["bash", "tools/build-ios.sh", "--mode", mode, "--config", str(config_path),
                       "--output", str(dest)]
                with subprocess.Popen(cmd, cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                      text=True, errors="replace", bufsize=1) as proc:
                    for line in proc.stdout:
                        log.write(line)
                        print(line, end="", flush=True)
                    if proc.wait():
                        raise subprocess.CalledProcessError(proc.returncode, cmd)
            report["products"][mode] = inspect_app(dest, mode)
            if mode == "simulator":
                report["storekit_test"] = test_storekit(dest)
            if mode == "unsigned-device":
                report["release_archive"] = json.loads(output(
                    sys.executable, ROOT / "tools/ios/audit_archive.py",
                    dest / "VOLLEYWAKE.xcarchive", "--unsigned-device", "--config", config_path,
                    "--packages", dest / "DerivedData/SourcePackages/artifacts",
                ))
        except Exception as error:
            report["error"] = {"mode": mode, "detail": str(error)}
            raise
        finally:
            (reports / "verification.json").write_text(json.dumps(report, indent=2) + "\n")
    with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as summary:
        summary.write("**Simulator and unsigned device linked** at `" + report["source"] + "`.\n\n")
        for mode, product in report["products"].items():
            summary.write(f"- {mode} · {product['sdk']} · arm64 · iOS 16+ · StoreKit 2, AdMob, UMP\n")
        summary.write("- Release archive · app and SDK privacy manifests and vendor signatures checked\n")


if __name__ == "__main__":
    main()
