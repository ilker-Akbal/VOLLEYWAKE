"""Prepare the pinned native test build in this project only."""

import argparse
import hashlib
import os
import shutil
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path

from canvas_template import specialize
from config_gate import read_config, validate

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / "build/release/1.0.0-build14"
CACHED_VENDOR = Path(os.getenv("VOLLEYWAKE_VENDOR_CACHE", ROOT / "build/phase-6/vendor"))
BILLING_SHA = "d28286d4e4c18725510980de01211d9b72501e7146d96817fa0c9999af9b0d22"
BILLING_COORDINATE = "com.android.billingclient:billing:9.1.0"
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


def prepare(variant="adtest", enable_live=False, license_checkout=False, license_rehearsal=False, production_checkout=False):
    settings = read_config()
    mode = validate(settings, variant, enable_live)
    if license_checkout and license_rehearsal:
        raise ValueError("rehearsal cannot open checkout")
    if (license_checkout or license_rehearsal) and variant != "adtest":
        raise ValueError(
            "License checkout builds require the monetization test preset."
        )
    if production_checkout and variant != "production":
        raise ValueError("Production checkout needs the production preset")
    if (production_checkout or enable_live) and not os.getenv("VOLLEY_FIREBASE_ANDROID_CONFIG"):
        raise ValueError("Publisher release requires the Firebase configuration matching this package")
    cloud_transactions = os.getenv("VOLLEY_CLOUD_TRANSACTIONS") == "1"
    if production_checkout and not cloud_transactions:
        raise ValueError("Store checkout requires the deployed transaction service")
    public_key = ""
    if license_checkout or production_checkout:
        sys.path.insert(0, str(ROOT / "tools/billing"))
        from export_gate import checkout_key
        public_key = checkout_key("license" if license_checkout else "production")
    elif variant in ("adtest","production") and os.getenv("VOLLEYWAKE_PLAY_PUBLIC_KEY"):
        sys.path.insert(0, str(ROOT / "tools/billing"))
        from export_gate import receipt_public_key
        public_key = receipt_public_key()
    has_billing = variant in ("adtest", "verification", "production")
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
    cached = CACHED_VENDOR / plugin.name
    if not plugin.exists() and cached.is_file() and digest(cached) == PLUGIN_SHA:
        shutil.copyfile(cached, plugin)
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
    variant_root = android / ("license_test" if license_checkout or license_rehearsal else variant)
    app = variant_root / "build"
    app.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(template) as z:
        # Godot's immutable template is the source for every edit below.
        for name in z.namelist():
            if not (app / name).exists():
                z.extract(name, app)

        library = f"libs/{flavor}/godot-lib.template_{flavor}.aar"
        specialize(z.read(library), app / library)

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
        if has_billing:
            deps += f'\n    {flavor}Implementation "{BILLING_COORDINATE}"\n'
            deps += f"""
    {flavor}Implementation "com.google.firebase:firebase-auth:24.0.1"
    {flavor}Implementation "androidx.credentials:credentials:1.5.0"
    {flavor}Implementation "androidx.credentials:credentials-play-services-auth:1.5.0"
    {flavor}Implementation "com.google.android.libraries.identity.googleid:googleid:1.1.1"
"""
        # Constraints upgrade these libraries only in variants that actually resolve them.
        deps += """
    constraints {
        implementation "com.google.guava:guava:33.8.0-android"
        implementation "com.google.protobuf:protobuf-javalite:3.25.9"
        implementation "com.squareup.okio:okio:3.4.0"
    }
"""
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
        if has_billing:
            gradle += (
                """
tasks.register("verifyVolleyPlayBilling") {
    doLast {
        def resolved = configurations.getByName("standardFLAVORRuntimeClasspath").resolvedConfiguration
        def aar = resolved.resolvedArtifacts.find { artifact ->
            artifact.moduleVersion.id.toString() == "PLAY_COORDINATE" && artifact.extension == "aar"
        }
        if (aar == null || java.security.MessageDigest.getInstance("SHA-256").digest(aar.file.bytes).encodeHex().toString() != "PLAY_SHA256") {
            throw new GradleException("Unexpected Google Play Billing AAR")
        }
    }
}
tasks.named("preBuild") { dependsOn("verifyVolleyPlayBilling") }
""".replace(
                    "FLAVOR", flavor.title()
                )
                .replace("PLAY_COORDINATE", BILLING_COORDINATE)
                .replace("PLAY_SHA256", BILLING_SHA)
            )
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
        if mode == "demo-only":
            for name, unit in (
                ("BANNER_UNIT", "9214589741"),
                ("INTERSTITIAL_UNIT", "1033173712"),
            ):
                meta.append(
                    f'<meta-data android:name="com.gerigonder.{name}" android:value="ca-app-pub-3940256099942544/{unit}"/>'
                )
        if mode == "disabled":
            meta = []
        elif mode == "publisher":
            for name, field in (("BANNER_UNIT", "android_banner_unit"), ("INTERSTITIAL_UNIT", "android_interstitial_unit")):
                meta.append(f'<meta-data android:name="com.gerigonder.{name}" android:value="{ids[field]}"/>')
        if has_billing:
            meta += [
                 '<meta-data android:name="org.godotengine.plugin.v2.VolleyAccount" android:value="com.gerigonder.account.VolleyAccount"/>',
                '<meta-data android:name="org.godotengine.plugin.v2.VolleyPlayBilling" android:value="com.gerigonder.billing.PlayBillingBridge"/>',
                f'<meta-data android:name="com.gerigonder.STORE_CHECKOUT" android:value="{str(bool(license_checkout or production_checkout)).lower()}"/>',
            ]
            if public_key:
                meta.append(f'<meta-data android:name="com.gerigonder.PLAY_PUBLIC_KEY" android:value="{public_key}"/>')
        for unused in (
            "AdView",
            "AdSize",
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
            "\n".join(meta) + "\n</application>",
        )
        manifest = manifest.replace(
            "<application\n",
            "\n".join(
                '<uses-permission android:name="' + p + '" tools:node="remove"/>'
                for p in perm
            )
            + "\n    <application\n",
        )
        if has_billing:
            manifest = manifest.replace("<application\n", '<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>\n    <application\n', 1)
            backup_dir = app / "src/main/res/xml"
            backup_dir.mkdir(parents=True, exist_ok=True)
            exclusion = '<exclude domain="root" path="."/><exclude domain="file" path="."/>'
            write(
                "src/main/res/xml/volley_backup_rules.xml",
                "<full-backup-content>" + exclusion + "</full-backup-content>",
            )
            write(
                "src/main/res/xml/volley_data_rules.xml",
                "<data-extraction-rules><cloud-backup>"
                + exclusion
                + "</cloud-backup><device-transfer>"
                + exclusion
                + "</device-transfer></data-extraction-rules>",
            )
            manifest = manifest.replace(
                'android:allowBackup="false"',
                'android:allowBackup="false" android:fullBackupContent="@xml/volley_backup_rules" android:dataExtractionRules="@xml/volley_data_rules"',
            )
        lang_xml = app / "src/main/res/xml/volley_locales.xml"
        lang_xml.parent.mkdir(parents=True, exist_ok=True)
        lang_xml.write_text('<locale-config xmlns:android="http://schemas.android.com/apk/res/android"><locale android:name="en"/><locale android:name="tr"/></locale-config>',encoding="utf8")
        manifest = manifest.replace("<application\n", '<application android:localeConfig="@xml/volley_locales"\n', 1)
        if flavor == "release":
            import re
            manifest = re.sub(r'\s+android:usesCleartextTraffic="[^"]*"', "", manifest)
            manifest = manifest.replace("<application ", '<application android:usesCleartextTraffic="false" ', 1)
        write("src/main/AndroidManifest.xml", manifest)
    notice = app / f"src/{flavor}/resources/META-INF/Poing-Studios-LICENSE.txt"
    java_dir = app / f"src/{flavor}/java/com/gerigonder/privacy"
    source = Path(__file__).with_name("native")
    billing_dir = app / f"src/{flavor}/java/com/gerigonder/billing"
    (billing_dir / "SecureSessionStore.java").unlink(missing_ok=True)
    for filename in ("PlayBillingBridge.java", "PlayReceipt.java", "OfferQuote.java"):
        if has_billing:
            billing_dir.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(
                ROOT / "tools/billing/native" / filename, billing_dir / filename
            )
        else:
            (billing_dir / filename).unlink(missing_ok=True)
    sys.path.insert(0, str(ROOT / "tools/account"))
    from android_config import install
    if has_billing:
        account_dir = app / f"src/{flavor}/java/com/gerigonder/account"
        account_dir.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / "tools/account/VolleyAccount.java", account_dir / "VolleyAccount.java")
        install(os.getenv("VOLLEY_FIREBASE_ANDROID_CONFIG"),app / f"src/{flavor}/assets/volley-account.json",
                "com.gerigonder.arcade.verification" if variant=="verification" else "com.gerigonder.arcade", cloud_transactions)
    targets = [
        app / f"libs/{flavor}/poing-godot-admob-{mod}-{flavor}.aar"
        for mod in ("ads", "core")
    ]
    if mode != "disabled":
        with zipfile.ZipFile(plugin) as z:
            for target in targets:
                target.write_bytes(z.read("ads/libs/" + target.name))
        notice.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(Path(__file__).with_name("Poing-LICENSE.txt"), notice)
        java_dir.mkdir(parents=True, exist_ok=True)
        for filename in ("ConsentGate.java", "BannerSlot.java"):
            shutil.copyfile(source / filename, java_dir / filename)
        shutil.copyfile(
            source / flavor / "ConsentParameters.java",
            java_dir / "ConsentParameters.java",
        )
    else:
        for file in [
            *targets,
            notice,
            java_dir / "ConsentGate.java",
            java_dir / "BannerSlot.java",
            java_dir / "ConsentParameters.java",
        ]:
            file.unlink(missing_ok=True)
    lockfile = "production.lockfile" if mode == "disabled" else "gradle.lockfile"
    locked = Path(__file__).with_name(lockfile).read_text()
    (app / "gradle.lockfile").write_text(
        locked.replace("standardDebug", "standard" + flavor.title())
    )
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
    parser.add_argument("--license-checkout", action="store_true")
    parser.add_argument("--license-rehearsal", action="store_true")
    parser.add_argument("--production-checkout", action="store_true")
    options = parser.parse_args()
    prepare(options.variant, options.enable_live, options.license_checkout, options.license_rehearsal, options.production_checkout)
