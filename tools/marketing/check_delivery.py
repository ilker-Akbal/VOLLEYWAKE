"""Verify the built public archives, private-build boundaries and the accepted Phase 6 hashes."""

import hashlib
import json
from pathlib import PurePosixPath
import re
from zipfile import ZipFile
import xml.etree.ElementTree as ET
from media_tools import ROOT, BUILD


def digest(stream):
    sha = hashlib.sha256()
    for block in iter(lambda: stream.read(1048576), b""):
        sha.update(block)
    return sha.hexdigest()


def file_hash(path):
    with path.open("rb") as f:
        return digest(f)


def main():
    qa = ROOT / "docs/media/phase7"
    last = json.loads(
        (ROOT / "docs/media/phase6/verification.json").read_text(encoding="utf8")
    )
    preserved = {name: spec["sha256"] for name, spec in last["files"].items()}
    preserved.update(last["phase5_sha256_preserved"])
    for name, expected in preserved.items():
        assert file_hash(ROOT / name) == expected, name
    pack = json.loads((qa / "packages.json").read_text())
    assert len(pack) == 5
    for record in pack:
        target = BUILD / "distribution" / record["name"]
        assert (
            file_hash(target) == record["sha256"]
            and target.stat().st_size == record["bytes"]
        ), target
        with ZipFile(target) as z:
            members = z.namelist()
            assert z.testzip() is None and len(set(members)) == record["members"]
            for name in members:
                dest = PurePosixPath(name)
                assert (
                    not dest.is_absolute()
                    and ".." not in dest.parts
                    and "\\" not in name
                )
                assert not set(dest.parts) & {
                    "__pycache__",
                    ".git",
                    ".godot",
                    "playtest-data",
                }
                assert (
                    dest.suffix.lower()
                    not in {
                        ".pck",
                        ".gd",
                        ".gdscript",
                        ".py",
                        ".ps1",
                        ".csv",
                        ".aab",
                        ".apk",
                        ".exe",
                        ".keystore",
                        ".pfx",
                        ".jks",
                        ".p12",
                        ".pem",
                    }
                    and dest.name != "app-ads.txt"
                ), name
                if target.name == "GeriGonder-PressKit.zip" and dest.suffix in {
                    ".md",
                    ".txt",
                    ".svg",
                }:
                    data = z.read(name)
                    assert not re.search(
                        rb"(?i)[A-Z]:[\\/](Users|Dev)[\\/]|BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY|ca-app-pub-\d{16}",
                        data,
                    ), name
            if "GooglePlay-Assets" in target.name:
                for slot in ("phone", "tablet7", "tablet10"):
                    for lang in ("en", "tr"):
                        assert all(
                            f"{slot}/{lang}/{i:02d}.png" in members for i in range(1, 7)
                        )
                assert (
                    len(
                        [
                            n
                            for n in members
                            if n.startswith("android-runtime-reference/")
                            and n.endswith(".png")
                        ]
                    )
                    == 7
                )
            if "Social-Videos" in target.name:
                assert sum(n.endswith(".mp4") for n in members) == 28
            if "Website" in target.name:
                assert {
                    "index.html",
                    "tr/index.html",
                    "app-ads.txt.example",
                    "press/GeriGonder-PressKit.zip",
                } <= set(members)
                with z.open("press/GeriGonder-PressKit.zip") as f:
                    assert digest(f) == file_hash(
                        BUILD / "distribution/GeriGonder-PressKit.zip"
                    )
            if "Brand-Concepts" in target.name:
                assert "marketing/preview/index.html" in members
    assert (ROOT / "marketing/.gdignore").exists()
    presets = (ROOT / "export_presets.cfg").read_text()
    filters = re.findall(r'^exclude_filter="([^"]*)"', presets, re.M)
    assert filters and all({"tests/*", "tools/*"} <= set(s.split(",")) for s in filters)
    assert not (ROOT / "marketing/website/app-ads.txt").exists()
    assert all(
        not line.strip() or line.lstrip().startswith("#")
        for line in (ROOT / "marketing/website/app-ads.txt.example")
        .read_text()
        .splitlines()
    )
    for svg in (ROOT / "marketing").rglob("*.svg"):
        node = ET.parse(svg).getroot()
        assert node.tag.endswith("svg") and not any(
            e.tag.endswith("script") for e in node.iter()
        ), svg
    check = {
        "baseline_commit": "bf37443",
        "game_version": "0.6.0",
        "preserved_artifacts": len(preserved),
        "phase6": list(last["files"]),
        "archives_verified": len(pack),
        "press_content_audit": True,
        "shipping_ignores_marketing_and_tools": True,
        "active_ad_seller_file": False,
        "human_sessions": 0,
        "revenue": 0,
        "physical_android_test": False,
        "ios_device_capture": False,
    }
    (qa / "delivery-checks.json").write_text(
        json.dumps(check, indent=2) + "\n", encoding="utf8"
    )
    print(len(preserved), "earlier hashes and", len(pack), "archives verified.")


if __name__ == "__main__":
    main()
