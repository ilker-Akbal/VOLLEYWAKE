"""Create the five portable distribution archives from explicit public asset lists."""

import hashlib
import json
import shutil
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED
from media_tools import BUILD, ROOT

M = ROOT / "marketing"
DIST = BUILD / "distribution"
EN = [
    "their-ammo",
    "perfect-catch",
    "perfect-return",
    "chain-reaction",
    "power-combo",
    "boss-counter",
]
ALLOWED = {
    ".md",
    ".txt",
    ".example",
    ".json",
    ".svg",
    ".png",
    ".webp",
    ".jpg",
    ".mp4",
    ".xml",
    ".css",
    ".html",
    ".js",
    ".woff2",
    ".zip",
}


def tree(root, dest, suffixes=None):
    return {
        dest + "/" + p.relative_to(root).as_posix(): p
        for p in root.rglob("*")
        if p.is_file() and (not suffixes or p.suffix.lower() in suffixes)
    }


def write(kind, members):
    path = DIST / f"GeriGonder-{kind}.zip"
    DIST.mkdir(parents=True, exist_ok=True)
    temp = path.with_suffix(".partial")
    with ZipFile(temp, "w") as archive:
        for name, p in sorted(members.items()):
            name = name.lstrip("/")
            if (
                not p.is_file()
                or p.suffix.lower() not in ALLOWED
                or ".." in name.split("/")
                or name.startswith(".")
                or p.name == "app-ads.txt"
            ):
                raise ValueError((name, p))
            info = ZipInfo(name, date_time=(2026, 11, 26, 0, 0, 0))
            info.compress_type = ZIP_DEFLATED
            info.external_attr = 0o100644 << 16
            archive.writestr(info, p.read_bytes(), compresslevel=4)
    with ZipFile(temp) as archive:
        if archive.testzip() or len(archive.namelist()) != len(members):
            raise ValueError(kind)
    temp.replace(path)
    print(path.name, path.stat().st_size, len(members), flush=True)
    return {
        "name": path.name,
        "bytes": path.stat().st_size,
        "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
        "members": len(members),
    }


def main():
    reports = []
    licenses = {
        f"licenses/{p.name}": p for p in (ROOT / "assets/fonts").glob("*-OFL.txt")
    }
    press = {
        **licenses,
        **tree(M / "presskit", ""),
        **tree(M / "store/feature", "feature", {".png"}),
    }
    for name in ("lockup-dark", "lockup-light", "mono", "symbol"):
        for ext in (".svg", ".png"):
            press["logos/" + name + ext] = M / "brand" / (name + ext)
    for name, p in {
        "play-512.png": "play-512.png",
        "master-1024.png": "catch-shield/master.png",
        "concepts.png": "concepts.png",
    }.items():
        press["icons/" + name] = M / "icons" / p
    for lang in ("en", "tr"):
        press.update(
            tree(M / "screenshots/phone" / lang, "screenshots/" + lang, {".png"})
        )
        press["video/gameplay-trailer-" + lang + ".mp4"] = (
            M / "trailers" / lang / "gameplay-trailer.mp4"
        )
    for name in EN:
        press["video/" + name + ".mp4"] = M / "social/en" / (name + ".mp4")
        press["video/originals/" + name + ".mp4"] = M / "social/clean" / (name + ".mp4")
    press["video/gameplay-trailer-clean.mp4"] = (
        M / "trailers/clean/gameplay-trailer.mp4"
    )
    reports.append(write("PressKit", press))
    public_press = M / "website/press/GeriGonder-PressKit.zip"
    public_press.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(DIST / reports[-1]["name"], public_press)
    play = {
        **tree(M / "store/google", ""),
        **tree(M / "store/feature", "feature", {".png"}),
        "icon/play-512.png": M / "icons/play-512.png",
        **licenses,
    }
    for lang in ("en", "tr"):
        play.update(
            tree(M / "screenshots/phone" / lang, "clean-phone/" + lang, {".png"})
        )
        play["listing/" + lang + ".md"] = (
            ROOT / "docs" / ("STORE_LISTING_" + lang.upper() + ".md")
        )
    play.update(tree(M / "screenshots/hud-free", "hud-free", {".png"}))
    play.update(
        tree(
            M / "screenshots/android-reference",
            "android-runtime-reference",
            {".md", ".png", ".json"},
        )
    )
    reports.append(write("GooglePlay-Assets", play))
    social = {
        **tree(M / "social", "social", {".mp4"}),
        **tree(M / "trailers", "trailer", {".mp4"}),
        **licenses,
        "production-notes.md": M / "trailers/README.md",
        "capture-events.json": ROOT / "docs/media/phase7/capture-events.json",
        "codec-audio-checks.json": ROOT / "docs/media/phase7/video-checks.json",
    }
    reports.append(write("Social-Videos", social))
    brand = {
        **tree(M / "brand", "marketing/brand"),
        **tree(M / "icons", "marketing/icons"),
        **tree(M / "preview", "marketing/preview"),
        **tree(M / "website/fonts", "marketing/website/fonts"),
        "docs/BRAND_RESEARCH.md": ROOT / "docs/BRAND_RESEARCH.md",
        "docs/media/phase7/name-screen.json": ROOT
        / "docs/media/phase7/name-screen.json",
        **tree(M / "store/feature", "marketing/store/feature", {".svg", ".png"}),
    }
    for p in (ROOT / "assets/fonts").glob("*-OFL.txt"):
        brand["assets/fonts/" + p.name] = p
    for lang in ("en", "tr"):
        brand.update(tree(M / "social" / lang, "marketing/social/" + lang, {".mp4"}))
        brand.update(
            tree(
                M / "website/media" / lang, "marketing/website/media/" + lang, {".webp"}
            )
        )
        brand["marketing/trailers/" + lang + "/gameplay-trailer.mp4"] = (
            M / "trailers" / lang / "gameplay-trailer.mp4"
        )
    reports.append(write("Brand-Concepts", brand))
    reports.append(write("Website", tree(M / "website", "")))
    out = ROOT / "docs/media/phase7/packages.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(reports, indent=2) + "\n", encoding="utf8")


if __name__ == "__main__":
    main()
