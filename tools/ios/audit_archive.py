"""Inspect an iOS Xcode archive and its resolved Google SDKs on macOS."""

import argparse
import base64
import os
import json
import plistlib
import subprocess
from pathlib import Path

from build import HERE, account_data_types, inputs


def read_plist(path):
    return plistlib.loads(path.read_bytes())


def require(condition, message):
    if not condition:
        raise ValueError(message)


def audit(archive, config, packages, *, signed=True):
    mode = "distribution" if signed else "unsigned-device"
    _, ad_units = inputs(config, mode)
    applications = list((archive / "Products/Applications").glob("*.app"))
    require(len(applications) == 1, "Expected one archived application")
    app = applications[0]
    if signed:
        subprocess.run(["codesign", "--verify", "--deep", "--strict", str(app)], check=True)
    else:
        require(not (app / "embedded.mobileprovision").exists(), "Signing profile in unsigned archive")
    info = read_plist(app / "Info.plist")
    for key, value in {
        "CFBundleIdentifier": config["bundle_id"],
        "CFBundleShortVersionString": "1.0.0",
        "CFBundleVersion": str(config["build_number"]),
        "MinimumOSVersion": "16.0",
        "VolleyStoreEnvironment": ("distribution" if signed else "sandbox")
        if config["enable_billing"] else "closed",
        "VolleyAdsEnabled": config["enable_ads"],
        "VolleyUsesTracking": config["uses_tracking"],
    }.items():
        require(info.get(key) == value, "Unexpected " + key)
    require(
        int(info["DTSDKName"].removeprefix("iphoneos").split(".")[0]) >= 26,
        "iOS SDK < 26",
    )
    require(
        info.get("UISupportedInterfaceOrientations")
        == ["UIInterfaceOrientationPortrait"],
        "Orientation mismatch",
    )
    require(
        bool(list(app.rglob("*.storyboardc"))) and info.get("UILaunchStoryboardName"),
        "Missing launch storyboard",
    )
    require(
        all(
            (app / (lang + ".lproj") / "InfoPlist.strings").is_file()
            for lang in ("en", "tr")
        ),
        "Native localization missing",
    )
    require(
        not list(app.rglob("*.storekit")),
        "Development StoreKit configuration inside application",
    )
    require(
        bool(info.get("NSUserTrackingUsageDescription")) == config["uses_tracking"],
        "ATT text mismatch",
    )
    firebase = app / "GoogleService-Info.plist"
    if signed and os.getenv("IOS_FIREBASE_CONFIG_B64"):
        require(firebase.is_file(), "Signed app lacks its registered Firebase client")
        expected_client = plistlib.loads(base64.b64decode(os.environ["IOS_FIREBASE_CONFIG_B64"], validate=True))
        require(read_plist(firebase) == expected_client and expected_client["BUNDLE_ID"] == info["CFBundleIdentifier"],
                "Signed app Firebase client mismatch")
        schemes = [scheme for group in info.get("CFBundleURLTypes", []) for scheme in group.get("CFBundleURLSchemes", [])]
        require(expected_client["REVERSED_CLIENT_ID"] in schemes, "Google login callback URL missing")
        require(info.get("VolleyCloudTransactionsEnabled") is config.get("cloud_transactions", False),
                "Signed app cloud configuration mismatch")
    require(info.get("VolleySandboxCheckoutOnly") is config.get("sandbox_checkout_only", True),
            "Signed StoreKit environment restriction mismatch")
    actual = read_plist(app / "PrivacyInfo.xcprivacy")
    expected = read_plist(HERE / "PrivacyInfo.xcprivacy")
    if firebase.is_file():
        declared = {row["NSPrivacyCollectedDataType"] for row in actual["NSPrivacyCollectedDataTypes"]}
        intended = {"NSPrivacyCollectedDataType"+kind for kind in account_data_types(config.get("cloud_transactions",False))}
        require(declared == intended, "First-party privacy declarations differ from enabled account services")

    def reasons(manifest):
        return {
            r["NSPrivacyAccessedAPIType"]: set(r["NSPrivacyAccessedAPITypeReasons"])
            for r in manifest["NSPrivacyAccessedAPITypes"]
        }

    expected_reasons = reasons(expected)
    if config["enable_ads"]:
        expected_reasons["NSPrivacyAccessedAPICategoryUserDefaults"] = {"CA92.1"}
    require(reasons(actual) == expected_reasons, "Unexpected first-party API reasons")
    require(
        actual["NSPrivacyTracking"] == config["uses_tracking"],
        "Tracking declaration mismatch",
    )
    require(
        set(actual["NSPrivacyTrackingDomains"])
        == set(config.get("tracking_domains", []) if config["uses_tracking"] else []),
        "Tracking domain mismatch",
    )
    manifests = [str(p.relative_to(app)) for p in app.rglob("PrivacyInfo.xcprivacy")]
    for sdk in ("GoogleMobileAds", "UserMessagingPlatform"):
        present = any(sdk.lower() in name.lower() for name in manifests)
        require(
            present == config["enable_ads"], "SDK privacy manifest mismatch: " + sdk
        )
        if present:
            require(
                packages and packages.is_dir(),
                "Pass the Xcode SourcePackages/artifacts directory",
            )
            vendors = list(packages.rglob(sdk + ".xcframework"))
            require(bool(vendors), "Missing resolved SDK: " + sdk)
            for vendor in vendors:
                subprocess.run(
                    ["codesign", "--verify", "--strict", str(vendor)], check=True
                )
    if config["enable_ads"]:
        if config["uses_tracking"]:
            mobile_ads = [
                read_plist(app / name) for name in manifests
                if "googlemobileads" in name.lower()
            ]
            require(any(
                item.get("NSPrivacyCollectedDataType") == "NSPrivacyCollectedDataTypeDeviceID"
                and item.get("NSPrivacyCollectedDataTypeTracking") is True
                for manifest in mobile_ads
                for item in manifest.get("NSPrivacyCollectedDataTypes", [])
            ), "Signed Google Mobile Ads manifest must declare Device ID tracking")
        require(
            info.get("GADApplicationIdentifier") == ad_units["app_id"],
            "Wrong AdMob application",
        )
        for key, field in (
            ("VolleyBanner", "banner"),
            ("VolleyInterstitial", "interstitial"),
            ("VolleyRewarded", "rewarded"),
        ):
            require(info.get(key) == ad_units[field], "Wrong ad unit: " + key)
        require(
            {x["SKAdNetworkIdentifier"] for x in info["SKAdNetworkItems"]}
            == set(json.loads((HERE / "skadnetworks.json").read_text())),
            "SKAdNetwork list mismatch",
        )
    print(
        json.dumps(
            {
                "bundle": info["CFBundleIdentifier"],
                "build": info["CFBundleVersion"],
                "sdk": info["DTSDKName"],
                "signed": signed,
                "privacy_manifests": manifests,
                "att_usage_description": bool(info.get("NSUserTrackingUsageDescription")),
                "tracking_domains": actual["NSPrivacyTrackingDomains"],
            },
            indent=2,
        )
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("--config", required=True, type=Path)
    parser.add_argument("--unsigned-device", action="store_true")
    parser.add_argument(
        "--packages",
        type=Path,
        help="Resolved SourcePackages/artifacts when ads are enabled",
    )
    args = parser.parse_args()
    audit(
        args.archive,
        json.loads(args.config.read_text(encoding="utf-8-sig")),
        args.packages,
        signed=not args.unsigned_device,
    )
