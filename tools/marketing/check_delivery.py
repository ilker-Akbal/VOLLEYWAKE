"""Verify local Phase 9 press/website archives against the station media and distribution boundaries."""

import hashlib
import json
import re
import xml.etree.ElementTree as ET
from pathlib import PurePosixPath
from zipfile import ZipFile

from media_tools import ROOT
from package_media import DIST


def digest(stream):
    sha = hashlib.sha256()
    for block in iter(lambda: stream.read(1048576), b""):
        sha.update(block)
    return sha.hexdigest()


def file_hash(path):
    with path.open("rb") as f:
        return digest(f)


def main():
    media_version = None
    pack = json.loads((DIST / "packages.json").read_text(encoding="utf8"))
    assert len(pack) == 5
    for record in pack:
        target = DIST / record["name"]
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
                if target.name == "VOLLEYWAKE-PressKit.zip" and dest.suffix in {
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
                for lang in ("en", "tr"):
                    assert all(
                        f"phone/{lang}/{i:02d}.png" in members for i in range(1, 7)
                    )
                media_version = json.loads(z.read("capture-sources.json"))["version"]
                assert media_version in {"0.9.1", "0.10.0","0.10.1"}
            if "Social-Videos" in target.name:
                assert {n for n in members if n.endswith(".mp4")} == {
                    f"video/{kind}-{lang}.mp4"
                    for lang in ("en", "tr")
                    for kind in ("gameplay", "trailer")
                }
            if "Website" in target.name:
                assert {"index.html", "tr/index.html", "app-ads.txt.example"} <= set(
                    members
                )
                assert all(not n.endswith(".zip") for n in members)
                for lang in ("en", "tr"):
                    with z.open(f"media/{lang}/trailer.mp4") as stream:
                        assert digest(stream) == file_hash(
                            ROOT / f"marketing/website/media/{lang}/trailer.mp4"
                        )
            if "Brand-Concepts" in target.name:
                assert "marketing/preview/index.html" in members
    assert (ROOT / "marketing/.gdignore").exists()
    presets = (ROOT / "export_presets.cfg").read_text()
    filters = re.findall(r'^exclude_filter="([^"]*)"', presets, re.MULTILINE)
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
        "baseline_commit": "385a58750eab0f104c0653eab65cea05520141e3",
        "game_version": media_version,
        "archives_verified": len(pack),
        "press_content_audit": True,
        "shipping_ignores_marketing_and_tools": True,
        "active_ad_seller_file": False,
        "physical_android_test": False,
        "ios_device_capture": False,
    }
    (DIST / "delivery-checks.json").write_text(
        json.dumps(check, indent=2) + "\n", encoding="utf8"
    )
    print(len(pack), "Phase 9 archives verified.")


if __name__ == "__main__":
    main()
