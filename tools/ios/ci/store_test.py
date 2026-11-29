"""Run the eight-SKU StoreKit configuration on an actual iPhone Simulator."""
import json
import os
from pathlib import Path
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[3]
# SKTestSession cannot mutate the local store on the preinstalled 26.4/26.5
# CLI runtimes (Apple FB22237318). The release archive still uses Xcode 26.6.
os.environ["DEVELOPER_DIR"] = "/Applications/Xcode_26.2.app/Contents/Developer"
TEMP = Path(os.environ["RUNNER_TEMP"])
DIR = TEMP / "storekit-lifecycle"
DIR.mkdir(exist_ok=True)
(DIR / "Host.swift").write_text("""import UIKit
@main class Host: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let screen = UIWindow(frame: UIScreen.main.bounds)
        screen.rootViewController = UIViewController()
        screen.makeKeyAndVisible()
        window = screen
        return true
    }
}
""")
shutil.copy2(ROOT / "tools/ios/ci/StoreLifecycleTests.swift", DIR)
shutil.copy2(ROOT / "tools/ios/VolleyWake.storekit", DIR)
env = dict(os.environ, BUNDLE_GEMFILE=str(ROOT/"tools/ios/Gemfile"),
           BUNDLE_FROZEN="true", BUNDLE_PATH=str(ROOT/"build/ios-cache/gems"))
subprocess.run(["bundle","install"],env=env,check=True)
project = DIR / "StoreLifecycle.xcodeproj"
subprocess.run(["bundle","exec","ruby",ROOT/"tools/ios/ci/store_tests.rb",project],env=env,check=True)
groups = json.loads(subprocess.check_output(["xcrun","simctl","list","devices","available","-j"]))["devices"]
phones = [dev for runtime,devices in groups.items() if runtime.endswith(".iOS-26-2") for dev in devices
          if dev.get("isAvailable") and "iPhone" in dev["name"]]
if not phones:
    raise RuntimeError("The standard runner has no available iPhone simulator")
phone = phones[0]
subprocess.run(["xcodebuild","test","-project",project,"-scheme","VolleyStoreTests",
                "-destination","id="+phone["udid"],"-derivedDataPath",DIR/"DerivedData",
                "-parallel-testing-enabled","NO","-only-testing:VolleyStoreTests/StoreLifecycleTests"],check=True)
print("StoreKit XCTest passed on",phone["name"],flush=True)
with open(os.environ["GITHUB_STEP_SUMMARY"],"a",encoding="utf-8") as out:
    out.write("StoreKit Xcode test passed on "+phone["name"]+": account token, unfinished delivery, permanent restore and refund.\n")
