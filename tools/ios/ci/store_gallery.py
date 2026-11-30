"""Capture the actual game at the native pixel size of each App Store display family."""
import json
import os
import plistlib
import struct
import subprocess
import time
from pathlib import Path

MODELS = {
    "iphone": ("iPhone 17 Pro", "iPhone 16 Pro"),
    "iphone-large": ("iPhone 17 Pro Max", "iPhone 16 Pro Max"),
    "ipad": ("iPad Pro 13-inch (M5)", "iPad Pro 13-inch (M4)"),
}
SIZES = {"iphone": {(1206, 2622)}, "iphone-large": {(1320, 2868)}, "ipad": {(2064, 2752), (2048, 2732)}}


def sim(*args, timeout=35):
    # Use the runner's selected CoreSimulator tool, as in the verified XCTest host.
    # Long-running system services must not inherit a captured stdout pipe.
    command = ["xcrun", "simctl", *map(str, args)]
    print("simctl", args[0], flush=True)
    if args[0] in ("list", "get_app_container"):
        return subprocess.check_output(command, text=True, timeout=timeout).strip()
    subprocess.run(command, check=True, timeout=timeout)
    return ""


def instrument_test_ads(shared):
    """Observe the real consent, configuration and ad request callbacks in the Simulator copy."""
    bridge = shared / "VolleyAds.mm"
    source = bridge.read_text()
    anchors = {
        "#import <AppTrackingTransparency/AppTrackingTransparency.h>": (
            (Path(__file__).with_name("gallery_privacy_probe.h.in")).read_text()
        ),
        '[self emit:"consent" token:flags value:(int32_t)error.code];':
            'VWGalleryObservation(@"ump_can_request_ads", @(info.canRequestAds));',
        "[sdk.requestConfiguration setPublisherFirstPartyIDEnabled:NO];":
            'VWGalleryObservation(@"publisher_id_disable_called", @YES);',
        "[sdk startWithCompletionHandler:^(GADInitializationStatus *status) {":
            'VWGalleryObservation(@"sdk_started", @YES);\n'
            '    VWGalleryObservation(@"personalization_disabled", @(sdk.requestConfiguration.publisherPrivacyPersonalizationState == GADPublisherPrivacyPersonalizationStateDisabled));',
        "[request registerAdNetworkExtras:extras];":
            'VWGalleryObservation(@"npa_request", @([extras.additionalParameters[@"npa"] isEqual:@"1"]));',
        "[ATTrackingManager requestTrackingAuthorizationWithCompletionHandler:^(ATTrackingManagerAuthorizationStatus status) {":
            'VWGalleryObservation(@"att_prompt_callback", @YES);',
    }
    for anchor, probe in anchors.items():
        if source.count(anchor) != 1:
            raise ValueError("Ad SDK bridge changed at " + anchor)
        source = source.replace(anchor, anchor + "\n    " + probe)
    switch = 'return [setting(@"VolleyAdsEnabled") boolValue];'
    if source.count(switch) != 1:
        raise ValueError("Simulator ad switch not found")
    source = source.replace(switch, 'return [setting(@"VolleyAdsEnabled") boolValue] && '
                            '![NSProcessInfo.processInfo.arguments containsObject:@"--volley-gallery"];')
    bridge.write_text(source)


def observe_test_ads(uid, original, bundle, dest):
    info = plistlib.loads((original / "Info.plist").read_bytes())
    if not info["VolleyAdsEnabled"] or info["VolleyUsesTracking"] or "3940256099942544" not in info["GADApplicationIdentifier"]:
        raise ValueError("Expected official demo ads with tracking disabled")
    sim("launch", uid, bundle, timeout=75)
    temporary = Path(sim("get_app_container", uid, bundle, "data")) / "tmp"
    report = {"sdk_started": False}
    until = time.monotonic() + 32
    while time.monotonic() < until:
        marker = temporary / "volley-gallery-privacy.json"
        if marker.is_file():
            report = json.loads(marker.read_text())
            if report.get("npa_request"):
                break
        time.sleep(.4)
    sim("terminate", uid, bundle)
    (dest / "ads-observation.json").write_text(json.dumps(report, indent=2))
    print("Simulator ad SDK observations:", report, flush=True)


def system_banner(bmp):
    # Sample the upper centre where iOS presents system notifications. The game's
    # dark HUD has sparse text there. This copy is for analysis only.
    data = bmp.read_bytes()
    offset, = struct.unpack_from("<I", data, 10)
    width, height = struct.unpack_from("<ii", data, 18)
    bits, = struct.unpack_from("<H", data, 28)
    if data[:2] != b"BM" or bits not in (24, 32) or width <= 0 or height == 0:
        raise ValueError("Unsupported sips bitmap")
    stride = ((width * bits + 31) // 32) * 4
    neutral = count = 0
    for y in range(max(1, int(abs(height) * .065))):
        row = offset + (height - 1 - y if height > 0 else y) * stride
        for x in range(int(width * .2), int(width * .8)):
            point = row + x * (bits // 8)
            rgb = data[point:point + 3]
            neutral += min(rgb) > 110 and max(rgb) - min(rgb) < 24
            count += 1
    return neutral / count > .20


def photograph(uid, shot):
    until = time.monotonic() + 25
    probe = shot.with_suffix(".bmp")
    try:
        while True:
            sim("io", uid, "screenshot", shot)
            subprocess.run(["sips", "-Z", "256", "-s", "format", "bmp", shot, "--out", probe],
                           stdout=subprocess.DEVNULL, check=True, timeout=8)
            if not system_banner(probe):
                return
            if time.monotonic() >= until:
                raise RuntimeError("System notification still covers " + shot.name)
            time.sleep(2)
    finally:
        probe.unlink(missing_ok=True)


def capture_gallery(folder, bundle, evidence):
    if bundle != "com.gerigonder.arcade.verification":
        raise ValueError("Gallery requires the isolated Simulator application")
    app, = (folder / "DerivedData/Build/Products/Debug-iphonesimulator").glob("*.app")
    info = plistlib.loads((app / "Info.plist").read_bytes())
    if info["CFBundleIdentifier"] != bundle or sorted(info["UIDeviceFamily"]) != [1, 2]:
        raise ValueError("Unexpected Simulator bundle or device families")
    runtimes = json.loads(sim("list", "devices", "available", "-j"))["devices"]
    devices, = [items for key, items in runtimes.items() if key.endswith(".iOS-26-2")]
    dest = evidence / "store-gallery"
    dest.mkdir(exist_ok=True)
    results = []
    ipad_only = os.environ.get("VOLLEY_GALLERY_IPAD_ONLY") == "true"
    for family, names in MODELS.items():
        if ipad_only and family != "ipad":
            continue
        device = next((d for name in names for d in devices if d.get("isAvailable") and d["name"] == name), None)
        if not device:
            raise ValueError(f"No supported {family} in iOS 26.2: {[d['name'] for d in devices]}")
        uid = device["udid"]
        if device["state"] != "Booted":
            sim("boot", uid)
        try:
            sim("bootstatus", uid, "-b", timeout=180)
            print(f"Installing on {device['name']}", flush=True)
            sim("install", uid, app, timeout=180)
            if family == "iphone":
                observe_test_ads(uid, app, bundle, dest)
            sim("launch", uid, bundle, "--", "--volley-gallery", timeout=75)
            data = Path(sim("get_app_container", uid, bundle, "data")) / "tmp/volley-gallery"
            data.mkdir(exist_ok=True)
            for locale in (["en"] if ipad_only else ["en", "tr"]):
                for scene in ["battle", "hangar", "map"]:
                    value = f"{locale}/{scene}"
                    temp = data / "next"
                    temp.write_text(value)
                    temp.replace(data / "request")
                    until = time.monotonic() + 32
                    while time.monotonic() < until:
                        if (data / "error").is_file() and (data / "error").read_text() == value:
                            raise RuntimeError("Game could not present " + value)
                        if (data / "ready").is_file() and (data / "ready").read_text() == value:
                            break
                        time.sleep(.2)
                    else:
                        raise TimeoutError(f"No rendered {device['name']} {value}")
                    filename = f"{family}-{locale}-{scene}.png"
                    shot = dest / filename
                    photograph(uid, shot)
                    with shot.open("rb") as image:
                        header = image.read(24)
                    size = struct.unpack(">II", header[16:])
                    if header[:8] != b"\x89PNG\r\n\x1a\n" or size not in SIZES[family]:
                        raise ValueError(f"Unexpected native display for {filename}: {size}")
                    results.append(dict(file=filename, device=device["name"], runtime="iOS 26.2", locale=locale,
                                        page=scene, width=size[0], height=size[1]))
                    (dest / "screens.json").write_text(json.dumps(results, indent=2))
                    print(f"Captured {device['name']} {value} {size}", flush=True)
        finally:
            sim("shutdown", uid, timeout=75)
    return results
