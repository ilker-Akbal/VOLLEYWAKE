"""Capture the actual Godot StorePage and compare each displayed price with StoreKit."""
import hashlib
import json
import os
import plistlib
import shutil
import subprocess
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent


def capture(folder, device, bundle, evidence):
    env = dict(os.environ, DEVELOPER_DIR="/Applications/Xcode_26.2.app/Contents/Developer",
               BUNDLE_GEMFILE=str(HERE.parent / "Gemfile"), BUNDLE_FROZEN="true",
               BUNDLE_PATH=str(HERE.parents[2] / "build/ios-cache/gems"))
    game, = (folder/"DerivedData/Build/Products/Debug-iphonesimulator").glob("*.app")
    info = plistlib.loads((game/"Info.plist").read_bytes())
    name = info["CFBundleExecutable"]
    if info["CFBundleIdentifier"] != bundle or bundle != "com.gerigonder.arcade.verification":
        raise ValueError("Expected the isolated Simulator game")
    harness = folder/"review-harness"
    harness.mkdir()
    project = harness/"Review.xcodeproj"
    shutil.copy2(HERE/"ReviewStoreTests.swift", harness)
    shutil.copy2(HERE.parent/"VolleyWake.storekit", harness)
    (harness/"Host.swift").write_text("import UIKit\n@main class Host: UIResponder, UIApplicationDelegate {}\n")
    subprocess.run(["bundle","exec","ruby",HERE/"review_target.rb",project,name,bundle],env=env,check=True,timeout=40)
    subprocess.run(["xcodebuild","-project",project,"-scheme","ReviewStoreTests","-destination","id="+device,
                    "-derivedDataPath",harness/"DerivedData","-parallel-testing-enabled","NO","build-for-testing"],
                   env=env,check=True,timeout=180)
    products = harness/"DerivedData/Build/Products"
    host = products/"Debug-iphonesimulator"/(name+".app")
    injected = host/"PlugIns/ReviewStoreTests.xctest"
    if not injected.is_dir():
        raise RuntimeError("XCTest did not build the review bundle")
    linked = subprocess.check_output(["otool","-L",injected/"ReviewStoreTests"],text=True,timeout=10)
    if name+".debug.dylib" in linked:
        raise RuntimeError("XCTest linked the placeholder host's debug library")
    # Keep the generated XCTest plug-in and injection frameworks and install the
    # actual built game, including its executable, frameworks, PCK and Info.plist.
    subprocess.run(["ditto",game,host],check=True,timeout=60)
    with (host/name).open("rb") as installed, (game/name).open("rb") as built:
        identical = hashlib.file_digest(installed,"sha256").digest() == hashlib.file_digest(built,"sha256").digest()
    if not identical:
        raise ValueError("Game executable was not installed in the test host")
    # Capture the game's own banner-free layout. The isolated review host uses
    # the existing native ad switch; the player profile and StoreKit stay intact.
    host_info = host/"Info.plist"
    capture_info = plistlib.loads(host_info.read_bytes())
    capture_info["VolleyAdsEnabled"] = False
    host_info.write_bytes(plistlib.dumps(capture_info,fmt=plistlib.FMT_BINARY))
    subprocess.run(["codesign","--force","--sign","-",host],check=True,timeout=40)
    runfile, = products.glob("*.xctestrun")
    target = evidence / "iap-review"
    target.mkdir(exist_ok=True)
    cmd = ["xcodebuild","-xctestrun",runfile,"-destination","id="+device,
           "-parallel-testing-enabled","NO","test-without-building"]
    with subprocess.Popen(cmd, env=env) as test:
        try:
            since = time.monotonic()
            while True:
                container = subprocess.run(["xcrun","simctl","get_app_container",device,bundle,"data"],
                                           capture_output=True, text=True, timeout=12)
                path = Path(container.stdout.strip())/"tmp/volley-review"
                if container.returncode == 0 and (path/"prices").is_file(): break
                if test.poll() is not None:
                    raise RuntimeError(f"Hosted StoreKit test exited with {test.returncode} before publishing prices")
                if time.monotonic()-since > 110:
                    raise TimeoutError("StoreKit price publication timed out")
                time.sleep(1)
            prices = json.loads((path/"prices").read_text())
            if len(prices) != 8: raise ValueError("Incomplete StoreKit catalogue")
            for sku, price in sorted(prices.items()):
                staging = path / "next"
                staging.write_text(sku)
                staging.replace(path / "select")
                until = time.monotonic() + 22
                while time.monotonic() < until:
                    try:
                        if json.loads((path/"ready").read_text()) == {"sku":sku, "price":price}: break
                    except (OSError, ValueError): pass
                    time.sleep(.2)
                else:
                    diagnostic = (path/"state").read_text() if (path/"state").is_file() else "no driver status"
                    raise RuntimeError(f"Store detail missing for {sku}: {diagnostic}")
                time.sleep(.25)
                subprocess.run(["xcrun","simctl","io",device,"screenshot",target/(sku+".png")],check=True,timeout=15)
            (path/"done").touch()
            if test.wait(timeout=90): raise RuntimeError("Hosted StoreKit verification failed")
            (target/"prices.json").write_text(json.dumps(prices,indent=2)+"\n")
        except Exception:
            subprocess.run(["xcrun","simctl","io",device,"screenshot",evidence/"review-diagnostic.png"],timeout=15)
            raise
        finally:
            if test.poll() is None:
                test.terminate()
                try: test.wait(timeout=10)
                except subprocess.TimeoutExpired: test.kill()
