"""Validate release bundles and measure device-specific signed split APK sets."""

import argparse
import hashlib
import json
import os
import re
import secrets
import subprocess
import tempfile
import urllib.request
import zipfile
from pathlib import Path
from xml.etree import ElementTree as ET
from inspect_apk import check_store_assets, elf_segments

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / "build/phase-8b"
CACHE = ROOT / "build/phase-6"
SHA = "a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29"
BT = "bundletool-all-1.18.3.jar"
ANDROID = "{http://schemas.android.com/apk/res/android}"


def run(*args, env=None):
    return subprocess.check_output(
        list(map(str, args)), encoding="utf8", errors="replace", env=env
    )


def bundletool():
    jar = CACHE / "vendor" / BT
    if not jar.exists():
        jar.parent.mkdir(parents=True, exist_ok=True)
        urllib.request.urlretrieve(
            "https://github.com/google/bundletool/releases/download/1.18.3/" + BT, jar
        )
    if hashlib.sha256(jar.read_bytes()).hexdigest() != SHA:
        raise ValueError("Unexpected bundletool checksum")
    return jar


def inventory(file):
    result = {}
    with zipfile.ZipFile(file) as z:
        for entry in z.infolist():
            n = entry.filename
            if re.search(
                r"(?:^|/)(tests|tools|docs|backend|marketing|playtest-data)/|\.(?:p12|jks|keystore|ps1)$",
                n,
                re.I,
            ):
                raise ValueError("Development file in package: " + n)
            if "/lib/" in "/" + n and n.endswith(".so"):
                kind = "native " + n.split("/")[-2] + "/" + n.split("/")[-1]
            elif n.endswith(".dex"):
                kind = "DEX"
            elif ".ctex" in n or "/art/" in n:
                kind = "art"
            elif "font" in n.lower():
                kind = "fonts"
            elif ".sample" in n or "audio" in n:
                kind = "audio"
            elif "shader" in n:
                kind = "shaders"
            elif "/assets/" in n or n.startswith("assets/"):
                kind = "other game data"
            else:
                kind = "android/container"
            result[kind] = result.get(kind, 0) + entry.compress_size
    return result


def verify(file, jar, qa, sign, bt):
    demo = "verification" in file.name
    variant = "verification" if demo else "production"
    prefix = qa / variant
    bundle = ["java", "-jar", jar]
    run(*bundle, "validate", "--bundle=" + str(file))
    xml = run(*bundle, "dump", "manifest", "--bundle=" + str(file), "--module=base")
    prefix.with_suffix(".xml").write_text(xml, encoding="utf8")
    root = ET.fromstring(xml)
    app = root.find("application")
    assert root.get("package") == "com.gerigonder.arcade" + (
        ".verification" if demo else ""
    )
    assert app.get(ANDROID + "debuggable", "false") == "false"
    assert (
        root.get(ANDROID + "versionName") == "0.7.0"
        and root.get(ANDROID + "versionCode") == "7"
    )
    assert (
        root.find("uses-sdk").get(ANDROID + "minSdkVersion") == "24"
        and root.find("uses-sdk").get(ANDROID + "targetSdkVersion") == "36"
    )
    with zipfile.ZipFile(file) as z:
        check_store_assets(z, "assetPackInstallTime/")
        names = z.namelist()
        dex = b"".join(z.read(n) for n in names if n.endswith(".dex"))
        assert (b"Lcom/google/android/ump/" in dex) == demo and (
            b"Lcom/google/android/libraries/ads/mobile/sdk/" in dex
        ) == demo
        assert (b"Lcom/android/billingclient/api/BillingClient;" in dex) == demo
        assert (b"Lcom/gerigonder/billing/PlayBillingBridge;" in dex) == demo
        assert ("ca-app-pub-3940256099942544/9214589741" in xml) == demo
        assert ("ca-app-pub-3940256099942544/1033173712" in xml) == demo
        if demo:
            checkout = app.find(
                "meta-data[@" + ANDROID + "name='com.gerigonder.LICENSE_CHECKOUT']"
            )
            assert checkout is not None and checkout.get(ANDROID + "value") == "false"
        assert b"geri_ump_eea" not in dex and b"geri_ump_reset" not in dex
        assert ("ca-app-pub-3940256099942544~3347511713" in xml) == demo and (
            "ca-app-pub-3940256099942544/5224354917" in xml
        ) == demo
        native = {
            n: elf_segments(z.read(n))
            for n in names
            if n.startswith("base/lib/") and n.endswith(".so")
        }
        assert native and all(
            rows and all(a >= 16384 and (v - o) % 16384 == 0 for o, v, a in rows)
            for rows in native.values()
        )
        for n in names:
            if "/assets/" in n and not n.endswith("/"):
                data = z.read(n)
                assert (
                    b"C:\\Dev\\geri-gonder" not in data
                    and b"C:/Dev/geri-gonder" not in data
                )
                if not demo:
                    assert b"ca-app-pub-3940256099942544" not in data
        assert all(
            any(n.endswith(font) for n in names)
            for font in ("Barlow-OFL.txt", "BarlowRegular-OFL.txt", "SpaceMono-OFL.txt")
        )
    perms = sorted(e.get(ANDROID + "name") for e in root.findall("uses-permission"))
    assert ("android.permission.INTERNET" in perms) == demo
    assert ("com.android.vending.BILLING" in perms) == demo
    assert not any("AD_ID" in p or "AD_SERVICES" in p for p in perms)
    assert (
        "jar verified"
        in run("jarsigner", "-J-Duser.language=en", "-verify", file).lower()
    )
    apks = prefix.with_suffix(".apks")
    run(
        *bundle,
        "build-apks",
        "--overwrite",
        "--bundle=" + str(file),
        "--output=" + str(apks),
        *sign,
    )
    data = {
        "name": file.name,
        "package": root.get("package"),
        "bytes": file.stat().st_size,
        "sha256": hashlib.sha256(file.read_bytes()).hexdigest(),
        "permissions": perms,
        "sdk_and_ump": demo,
        "debug_consent": False,
        "store_catalog_verified": True,
        "billing_sdk": "9.1.0" if demo else None,
        "checkout_enabled": False,
        "debuggable": False,
        "all_elf_16k": True,
        "validated": True,
        "compressed_entries": inventory(file),
        "abi_download": {},
    }
    for abi in ("arm64-v8a", "x86_64"):
        spec = qa / (abi + ".json")
        spec.write_text(
            json.dumps(
                {
                    "supportedAbis": [abi],
                    "supportedLocales": ["tr"],
                    "screenDensity": 320,
                    "sdkVersion": 36,
                }
            )
        )
        size = run(
            *bundle,
            "get-size",
            "total",
            "--apks=" + str(apks),
            "--device-spec=" + str(spec),
        )
        data["abi_download"][abi] = size.strip().splitlines()[-1]
    with zipfile.ZipFile(apks) as outer, tempfile.TemporaryDirectory() as d:
        for entry in outer.namelist():
            if not entry.startswith(("splits/", "asset-slices/")) or not entry.endswith(".apk"):
                continue
            path = Path(d) / Path(entry).name
            path.write_bytes(outer.read(entry))
            run(bt / "zipalign.exe", "-c", "-P", "16", "4", path)
            sig = run(bt / "apksigner.bat", "verify", "--verbose", path)
            assert re.search(r"v2 scheme[^\n]*true", sig)
    prefix.with_suffix(".json").write_text(json.dumps(data, indent=2))
    print(variant, data["abi_download"], flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--build-tools", type=Path, default=CACHE / "android-sdk/build-tools/36.0.0"
    )
    a = parser.parse_args()
    qa = BASE / "qa/bundles"
    qa.mkdir(parents=True, exist_ok=True)
    jar = bundletool()
    with tempfile.TemporaryDirectory(prefix="gerigonder-splits-") as tmp:
        key = Path(tmp) / "splits.p12"
        pw = Path(tmp) / "pass"
        pw.write_text(secrets.token_hex(24), encoding="ascii")
        env = dict(os.environ, GERI_SPLIT_SIGNING=pw.read_text())
        run(
            "keytool",
            "-genkeypair",
            "-storetype",
            "PKCS12",
            "-keystore",
            key,
            "-storepass:env",
            "GERI_SPLIT_SIGNING",
            "-alias",
            "splits",
            "-keyalg",
            "RSA",
            "-keysize",
            "2048",
            "-validity",
            "7",
            "-dname",
            "CN=GeriGonder Local Splits",
            env=env,
        )
        for filename in ("verification-release", "production-local"):
            verify(
                BASE / f"android/VOLLEYWAKE-{filename}.aab",
                jar,
                qa,
                [
                    "--ks=" + str(key),
                    "--ks-key-alias=splits",
                    "--ks-pass=file:" + str(pw),
                ],
                a.build_tools,
            )
