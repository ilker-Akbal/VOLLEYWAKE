"""Build a separate Android test instrument with the standard local Android debug identity."""

import argparse
import hashlib
import os
import re
from pathlib import Path
import subprocess
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[2]


def project_debug_key():
    # Match the Godot export editor's public development signing identity.
    settings = ROOT / "build/phase-6/export-editor/editor_data/editor_settings-4.7.tres"
    if settings.is_file():
        with settings.open(encoding="utf-8-sig") as handle:
            for line in handle:
                match = re.fullmatch(
                    r'export/android/debug_keystore = "([^"]+)"', line.strip()
                )
                if match and Path(match[1]).is_file():
                    return Path(match[1])
    return Path.home() / ".android/debug.keystore"


def build(sdk, bt, debug):
    sdk = sdk.resolve()
    tools = sdk / "build-tools" / bt
    jar = sdk / "platforms/android-36/android.jar"
    dest = ROOT / "build/phase-8a/qa/credential-test.apk"
    dest.parent.mkdir(parents=True, exist_ok=True)
    if not debug.is_file():
        raise FileNotFoundError(
            "The standard Android debug keystore is required for this test instrument"
        )
    with tempfile.TemporaryDirectory(dir=dest.parent, prefix="instrument-") as tmp:
        work = Path(tmp)

        def run(*command):
            subprocess.run(
                list(map(str, command)), check=True, cwd=work, stdout=subprocess.DEVNULL
            )

        (work / "AndroidManifest.xml").write_text(
            '<manifest xmlns:android="http://schemas.android.com/apk/res/android" '
            'package="com.gerigonder.credentialtest"><uses-sdk android:minSdkVersion="24" '
            'android:targetSdkVersion="36"/><application android:label="VOLLEYWAKE test instrument"/>'
            '<instrumentation android:name=".StoreKeyProbe" android:targetPackage="com.gerigonder.arcade"/></manifest>',
            encoding="utf8",
        )
        cache = (
            ROOT
            / "build/phase-6/gradle-cache/caches/modules-2/files-2.1/com.android.billingclient/billing/9.1.0"
        )
        aar = next(cache.rglob("billing-9.1.0.aar"))
        expected = "d28286d4e4c18725510980de01211d9b72501e7146d96817fa0c9999af9b0d22"
        if hashlib.sha256(aar.read_bytes()).hexdigest() != expected:
            raise ValueError("Unexpected Google Play Billing AAR")
        api = work / "billing-api.jar"
        with zipfile.ZipFile(aar) as archive:
            api.write_bytes(archive.read("classes.jar"))
        run(
            "javac",
            "--release",
            "8",
            "-encoding",
            "UTF-8",
            "-classpath",
            os.pathsep.join([str(jar), str(api)]),
            "-d",
            work,
            ROOT / "tests/android/StoreKeyProbe.java",
            ROOT / "tests/android/StoreBillingProbe.java",
        )
        run(
            tools / "d8.bat",
            "--lib",
            jar,
            "--min-api",
            "24",
            "--output",
            work,
            "--classpath",
            api,
            *((work / "com/gerigonder/credentialtest").glob("*.class")),
        )
        run(
            tools / "aapt2.exe",
            "link",
            "-I",
            jar,
            "--manifest",
            "AndroidManifest.xml",
            "-o",
            "unsigned.apk",
        )
        with zipfile.ZipFile(work / "unsigned.apk", "a") as package:
            package.write(work / "classes.dex", "classes.dex")
        run(tools / "zipalign.exe", "-f", "4", "unsigned.apk", "aligned.apk")
        # The public Android development credential only. Publisher signing inputs are never used here.
        env = dict(os.environ, VOLLEYWAKE_TEST_KEY_PASS="android")
        subprocess.run(
            [
                str(tools / "apksigner.bat"),
                "sign",
                "--ks",
                str(debug),
                "--ks-key-alias",
                "androiddebugkey",
                "--ks-pass",
                "env:VOLLEYWAKE_TEST_KEY_PASS",
                "--out",
                str(dest),
                str(work / "aligned.apk"),
            ],
            check=True,
            env=env,
            stdout=subprocess.DEVNULL,
        )
        run(tools / "apksigner.bat", "verify", dest)
    print(dest)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--sdk", type=Path, default=ROOT / "build/phase-6/android-sdk")
    p.add_argument("--build-tools", default="36.0.0")
    p.add_argument("--debug-keystore", type=Path, default=project_debug_key())
    a = p.parse_args()
    build(a.sdk, a.build_tools, a.debug_keystore.resolve())
