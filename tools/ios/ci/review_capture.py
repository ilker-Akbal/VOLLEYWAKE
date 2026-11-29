"""Capture the actual Godot StorePage and compare each displayed price with StoreKit."""
import json
import os
import shutil
import subprocess
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent


def capture(folder, device, bundle, evidence):
    env = dict(os.environ, DEVELOPER_DIR="/Applications/Xcode_26.2.app/Contents/Developer",
               BUNDLE_GEMFILE=str(HERE.parent / "Gemfile"), BUNDLE_FROZEN="true",
               BUNDLE_PATH=str(HERE.parents[2] / "build/ios-cache/gems"))
    project = folder / "VOLLEYWAKE.xcodeproj"
    shutil.copyfile(HERE / "ReviewStoreTests.swift", folder / "PublisherSources/ReviewStoreTests.swift")
    subprocess.run(["bundle", "exec", "ruby", HERE / "review_target.rb", project], env=env, check=True)
    target = evidence / "iap-review"
    target.mkdir(exist_ok=True)
    cmd = ["xcodebuild", "-project", project, "-scheme", "ReviewStoreTests", "-destination", "id="+device,
           "-derivedDataPath", folder/"DerivedData", "-parallel-testing-enabled", "NO", "test"]
    with subprocess.Popen(cmd, env=env) as test:
        try:
            since = time.monotonic()
            while True:
                container = subprocess.run(["xcrun","simctl","get_app_container",device,bundle,"data"],
                                           capture_output=True, text=True)
                path = Path(container.stdout.strip())/"tmp/volley-review"
                if container.returncode == 0 and (path/"prices").is_file(): break
                if test.poll() is not None or time.monotonic()-since > 300:
                    raise RuntimeError("StoreKit did not publish its eight Simulator prices")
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
                else: raise RuntimeError("Store detail or StoreKit price missing for " + sku)
                time.sleep(.25)
                subprocess.run(["xcrun","simctl","io",device,"screenshot",target/(sku+".png")],check=True)
            (path/"done").touch()
            if test.wait(timeout=90): raise RuntimeError("Hosted StoreKit verification failed")
            (target/"prices.json").write_text(json.dumps(prices,indent=2)+"\n")
        finally:
            if test.poll() is None: test.terminate()
