"""Prepare the pinned native test build in this project only."""

import argparse
import hashlib
import os
import shutil
import tempfile
import urllib.request
import zipfile
from pathlib import Path

from config_gate import read_config, validate

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / "build/phase-6"
TEMPLATE_SHA = "a15416b528efb0a19a7d187e4d9f4e5336d0689144b111329fb4bd12c4447ad3"
PLUGIN_SHA = "f7fdf644d50c0e231d8f02ae044057e489d0bcafcf50e908a4858477e7ee05ee"
GRADLE_SHA = "bd71102213493060956ec229d946beee57158dbd89d0e62b91bca0fa2c5f3531"
URL = "https://github.com/poingstudios/godot-admob-plugin/releases/download/v5.1.0/android-template-v4.7.2.zip"


def digest(path):
    sha = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1024 * 1024), b""):
            sha.update(block)
    return sha.hexdigest()


def prepare(variant="adtest", enable_live=False):
    settings = read_config()
    mode = validate(settings, variant, enable_live)
    flavor = "debug" if variant == "adtest" else "release"
    ids = settings.get("test" if mode == "demo-only" else "production", {})
    template = (
        Path(os.environ["APPDATA"])
        / "Godot/export_templates/4.7.2.stable/android_source.zip"
    )
    if digest(template) != TEMPLATE_SHA:
        raise ValueError("Android build template must match Godot 4.7.2 stable")
    vendor = BASE / "vendor"
    vendor.mkdir(parents=True, exist_ok=True)
    plugin = vendor / "android-template-v4.7.2.zip"
    if mode != "disabled" and (not plugin.is_file() or digest(plugin) != PLUGIN_SHA):
        with tempfile.NamedTemporaryFile(
            dir=vendor, suffix=".part", delete=False
        ) as target:
            staging = Path(target.name)
        try:
            urllib.request.urlretrieve(URL, staging)
            if digest(staging) != PLUGIN_SHA:
                raise ValueError("Unexpected Poing 5.1.0 archive")
            staging.replace(plugin)
        finally:
            staging.unlink(missing_ok=True)
    android = ROOT / "android"
    variant_root = android / variant
    app = variant_root / "build"
    app.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(template) as z:
        # Godot's immutable template is the source for every edit below.
        for name in z.namelist():
            if not (app / name).exists():
                z.extract(name, app)

        def original(name):
            return z.read(name).decode("utf8")

        def write(name, body):
            (app / name).write_text(body, encoding="utf8")

        write(
            "config.gradle",
            original("config.gradle")
            .replace("8.6.1", "8.13.2")
            .replace("36.1.0", "36.0.0")
            .replace("29.0.14206865", "28.2.13676358"),
        )
        write(
            "gradle/wrapper/gradle-wrapper.properties",
            original("gradle/wrapper/gradle-wrapper.properties").replace(
                "8.11.1-bin", "8.14.3-bin"
            )
            + "\ndistributionSha256Sum="
            + GRADLE_SHA
            + "\n",
        )
        write(
            "gradle.properties",
            original("gradle.properties")
            + "\norg.gradle.workers.max=4\norg.gradle.daemon=false\norg.gradle.vfs.watch=false\n",
        )
        deps = """
    debugImplementation "com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk:1.4.0"
    debugImplementation "com.google.android.ump:user-messaging-platform:4.0.0"
    debugImplementation "androidx.constraintlayout:constraintlayout:2.2.0"
"""
        deps = (
            deps.replace("debugImplementation", flavor + "Implementation")
            if mode != "disabled"
            else ""
        )
        gradle = original("build.gradle").replace(
            "dependencies {", "dependencies {" + deps, 1
        )
        gradle = gradle.replace(
            "if (hasCustomDebugKeystore()) {",
            "enableV2Signing true\n            enableV3Signing true\n            if (hasCustomDebugKeystore()) {",
        )
        gradle += '\nconfigurations.matching { it.name in ["standardDebugCompileClasspath", "standardDebugRuntimeClasspath"] }.configureEach { resolutionStrategy.activateDependencyLocking() }\n'
        gradle = gradle.replace(
            "File keystoreFile = new File(getReleaseKeystoreFile())",
            "enableV2Signing true\n            enableV3Signing true\n            File keystoreFile = new File(getReleaseKeystoreFile())",
        )
        gradle = gradle.replace("standardDebug", "standard" + flavor.title())
        write("build.gradle", gradle)
        meta = [
            '<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="'
            + ids.get("android_app_id", "")
            + '"/>',
            '<meta-data android:name="com.gerigonder.REWARDED_UNIT" android:value="'
            + ids.get("android_rewarded_unit", "")
            + '"/>',
            '<meta-data android:name="org.godotengine.plugin.v2.GeriConsent" android:value="com.gerigonder.privacy.ConsentGate"/>',
        ]
        for unused in (
            "AdView",
            "AdSize",
            "InterstitialAd",
            "RewardedInterstitialAd",
            "ConsentInformation",
            "UserMessagingPlatform",
            "AppOpenAd",
            "NativeOverlayAd",
        ):
            meta.append(
                '<meta-data android:name="org.godotengine.plugin.v2.PoingGodotAdMob'
                + unused
                + '" tools:node="remove"/>'
            )
        perm = [
            "android.permission.AD_ID",
            "android.permission.READ_BASIC_PHONE_STATE",
            "com.google.android.gms.permission.AD_ID",
            "android.permission.ACCESS_ADSERVICES_AD_ID",
            "android.permission.ACCESS_ADSERVICES_ATTRIBUTION",
            "android.permission.ACCESS_ADSERVICES_TOPICS",
        ]
        manifest = original("src/main/AndroidManifest.xml").replace(
            "</application>",
            ("\n".join(meta) if mode != "disabled" else "") + "\n</application>",
        )
        manifest = manifest.replace(
            "<application\n",
            "\n".join(
                '<uses-permission android:name="' + p + '" tools:node="remove"/>'
                for p in perm
            )
            + "\n    <application\n",
        )
        write("src/main/AndroidManifest.xml", manifest)
    notice = app / f"src/{flavor}/resources/META-INF/Poing-Studios-LICENSE.txt"
    java_dir = app / f"src/{flavor}/java/com/gerigonder/privacy"
    source = Path(__file__).with_name("native")
    targets = [
        app / f"libs/{flavor}/poing-godot-admob-{mod}-{flavor}.aar"
        for mod in ("ads", "core")
    ]
    if mode != "disabled":
        with zipfile.ZipFile(plugin) as z:
            for target in targets:
                target.write_bytes(z.read("ads/libs/" + target.name))
        locked = Path(__file__).with_name("gradle.lockfile").read_text()
        (app / "gradle.lockfile").write_text(
            locked.replace("standardDebug", "standard" + flavor.title())
        )
        notice.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(Path(__file__).with_name("Poing-LICENSE.txt"), notice)
        java_dir.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source / "ConsentGate.java", java_dir / "ConsentGate.java")
        shutil.copyfile(
            source / flavor / "ConsentParameters.java",
            java_dir / "ConsentParameters.java",
        )
    else:
        for file in [
            *targets,
            notice,
            java_dir / "ConsentGate.java",
            java_dir / "ConsentParameters.java",
            app / "gradle.lockfile",
        ]:
            file.unlink(missing_ok=True)
    (android / ".gdignore").touch()
    (app / ".gdignore").touch()
    (variant_root / ".build_version").write_text("4.7.2.stable\n", encoding="ascii")
    print(f"{variant}: Godot 4.7.2, provider={mode}, template={flavor}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--variant", choices=["adtest", "verification", "production"], default="adtest"
    )
    parser.add_argument("--enable-live", action="store_true")
    options = parser.parse_args()
    prepare(options.variant, options.enable_live)
