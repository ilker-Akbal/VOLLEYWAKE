"""Inspect actual APK contents and all ELF PT_LOAD offsets/alignments."""
import argparse
import hashlib
import json
import re
import struct
import subprocess
import zipfile
from pathlib import Path


def elf_segments(data):
    order = "<" if data[5] == 1 else ">"
    wide = data[4] == 2
    head = struct.unpack_from(
        order + ("HHIQQQIHHHHHH" if wide else "HHIIIIIHHHHHH"), data, 16
    )
    offset, stride, count = head[4], head[8], head[9]
    result = []
    for i in range(count):
        fields = struct.unpack_from(
            order + ("IIQQQQQQ" if wide else "IIIIIIII"), data, offset + i * stride
        )
        if fields[0] == 1:
            pos, address = (fields[2], fields[3]) if wide else (fields[1], fields[2])
            align = fields[-1]
            result.append([pos, address, align])
    return result


def check_store_assets(archive, prefix):
    root = Path(__file__).resolve().parents[2]
    path = prefix + "assets/resources/store/"
    catalog = json.loads(archive.read(path + "products.json"))
    expected = json.loads(
        (root / "resources/store/products.json").read_text(encoding="utf8")
    )
    assert catalog == expected and len(catalog) == 8
    assert path + "service.cfg" not in archive.namelist()


def inspect(apk, build_tools, variant, out, license_checkout=False):
    aapt = build_tools / "aapt.exe"

    def run(*cmd):
        return subprocess.check_output(
            [str(x) for x in cmd], encoding="utf8", errors="replace"
        )

    manifest = run(aapt, "dump", "xmltree", apk, "AndroidManifest.xml")
    badging = run(aapt, "dump", "badging", apk)
    with zipfile.ZipFile(apk) as z:
        poing_license = "META-INF/Poing-Studios-LICENSE.txt" in z.namelist()
        check_store_assets(z, "")
        entries = z.namelist()
        forbidden = [
            n
            for n in entries
            if re.search(
                r"(?:^|/)(tests|tools|docs|cloud|backend|marketing|playtest-data)/|\.(?:jks|keystore|ps1|p12)$",
                n,
                re.IGNORECASE,
            )
        ]
        assert not forbidden, forbidden
        elf = {}
        for n in z.namelist():
            if n.startswith("lib/") and n.endswith(".so"):
                elf[n] = elf_segments(z.read(n))
        dex = [z.read(n) for n in z.namelist() if re.fullmatch(r"classes\d*\.dex", n)]
    sdk = any(b"Lcom/google/android/libraries/ads/mobile/sdk/" in d for d in dex)
    ump = any(b"Lcom/google/android/ump/" in d for d in dex)
    billing = any(b"Lcom/android/billingclient/api/BillingClient;" in d for d in dex)
    bridge = any(b"Lcom/gerigonder/billing/PlayBillingBridge;" in d for d in dex)
    account = any(b"Lcom/gerigonder/account/VolleyAccount;" in d for d in dex)
    is_demo = variant in ("adtest", "verification")
    checkout = re.search(
        r"com\.gerigonder\.STORE_CHECKOUT[^\n]+\n\s+A: android:value[^\n]+\(type 0x12\)0x([0-9a-f]+)",
        manifest,
    )
    if is_demo:
        assert checkout and (int(checkout[1], 16) != 0) == license_checkout
        assert re.search(
            r'com\.google\.android\.play\.billingclient\.version[^\n]+\n[^\n]+"9\.1\.0"',
            manifest,
        )
        assert re.search(r"android:allowBackup[^\n]+\(type 0x12\)0x0", manifest)
        assert (
            "android:dataExtractionRules" in manifest
            and "android:fullBackupContent" in manifest
        )
    else:
        assert checkout is None and not license_checkout
    package = "com.gerigonder.arcade" + (
        ".verification" if variant == "verification" else ""
    )
    result = {
        "debuggable": "application-debuggable" in badging,
        "debug_consent": any(b"geri_ump_eea" in d for d in dex),
        "demo_unit": "ca-app-pub-3940256099942544/5224354917" in manifest,
        "forbidden_files": forbidden,
        "artifact": apk.name,
        "bytes": apk.stat().st_size,
        "sha256": hashlib.sha256(apk.read_bytes()).hexdigest(),
        "manifest_permissions": sorted(
            set(re.findall(r"uses-permission: name='([^']+)'", badging))
        ),
        "manifest_package": badging.splitlines()[0],
        "min_sdk": int(re.search(r"sdkVersion:'(\d+)'", badging)[1]),
        "target_sdk": int(re.search(r"targetSdkVersion:'(\d+)'", badging)[1]),
        "native_abis": sorted({n.split("/")[1] for n in elf}),
        "elf": elf,
        "all_loads_16k": bool(elf)
        and all(
            rows and all(a >= 16384 and (v - o) % 16384 == 0 for o, v, a in rows)
            for rows in elf.values()
        ),
        "sdk": sdk,
        "play_billing": billing,
        "billing_bridge": bridge,
        "billing_library_version": "9.1.0" if billing else None,
        "license_checkout": license_checkout,
        "store_catalog_verified": True,
        "banner_demo": "ca-app-pub-3940256099942544/9214589741" in manifest,
        "interstitial_demo": "ca-app-pub-3940256099942544/1033173712" in manifest,
        "ump": ump,
        "demo_app_id": "ca-app-pub-3940256099942544~3347511713" in manifest,
    }
    signature = run(build_tools / "apksigner.bat", "verify", "--verbose", apk)
    result["signature_v2_v3"] = all(
        re.search(r"v" + str(i) + r" scheme[^\n]*true", signature) for i in [2, 3]
    )
    run(build_tools / "zipalign.exe", "-c", "-P", "16", "4", apk)
    result["zipalign_16k"] = True
    out.mkdir(parents=True, exist_ok=True)
    (out / (variant + "-manifest.txt")).write_text(manifest, encoding="utf8")
    (out / (variant + "-package.json")).write_text(
        json.dumps(result, indent=2), encoding="utf8"
    )
    assert (
        result["native_abis"] == ["arm64-v8a", "x86_64"]
        and result["signature_v2_v3"]
        and result["all_loads_16k"]
    )
    assert result["min_sdk"] == 24 and result["target_sdk"] == 36
    assert "versionName='1.0.0'" in badging and "versionCode='14'" in badging
    assert "VOLLEYWAKE" in badging
    assert billing == bridge == is_demo
    assert ("com.android.vending.BILLING" in result["manifest_permissions"]) == is_demo
    assert result["banner_demo"] == result["interstitial_demo"] == is_demo
    assert f"name='{package}'" in badging
    assert result["debuggable"] == (variant in ("adfree", "adtest"))
    assert result["debug_consent"] == (variant == "adtest")
    assert result["demo_unit"] == is_demo
    for present in [
        sdk,
        ump,
        result["demo_app_id"],
        poing_license,
        "android.permission.INTERNET" in result["manifest_permissions"],
    ]:
        assert present == is_demo, (variant, present)
    assert account == is_demo
    unexpected = set(result["manifest_permissions"]) - {
        "android.permission.VIBRATE",
        "com.android.vending.BILLING",
        "android.permission.INTERNET",
        "android.permission.ACCESS_NETWORK_STATE",
        "android.permission.WAKE_LOCK",
        "android.permission.FOREGROUND_SERVICE",
        package + ".DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION",
    }
    if account:
        unexpected -= {"android.permission.USE_BIOMETRIC","android.permission.USE_FINGERPRINT","com.google.android.providers.gsf.permission.READ_GSERVICES"}
    if unexpected:
        raise ValueError(f"Unexpected merged permissions: {unexpected}")
    print(variant, result["bytes"], "ELF/ZIP16K + v2/v3 verified")


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("apk", type=Path)
    p.add_argument("tools", type=Path)
    p.add_argument(
        "variant", choices=["adfree", "adtest", "verification", "production"]
    )
    p.add_argument("out", type=Path)
    p.add_argument("--license-checkout", action="store_true")
    a = p.parse_args()
    inspect(a.apk, a.tools, a.variant, a.out, a.license_checkout)
