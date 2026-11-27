"""Package the checked Phase 9 marketing sources into local distribution archives."""

import hashlib
import json
from pathlib import PurePosixPath
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from media_tools import ROOT
from screenshots import verify as verify_screens

MARKET = ROOT / "marketing"
BUILD = ROOT / "build/phase-10/0.10.1"
DIST = BUILD / "distribution"
LANGS = ("en", "tr")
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
}


def tree(root, dest, extensions):
    return {
        str(PurePosixPath(dest) / p.relative_to(root).as_posix()): p
        for p in root.rglob("*")
        if p.is_file() and p.suffix.lower() in extensions
    }


def write(kind, members):
    path = DIST / f"VOLLEYWAKE-{kind}.zip"
    DIST.mkdir(parents=True, exist_ok=True)
    temp = path.with_suffix(".partial")
    with ZipFile(temp, "w") as archive:
        for name, source in sorted(members.items()):
            target = PurePosixPath(name)
            if (
                not source.is_file()
                or source.suffix.lower() not in ALLOWED
                or target.is_absolute()
                or ".." in target.parts
                or any(p.startswith(".") for p in target.parts)
                or source.name == "app-ads.txt"
            ):
                raise ValueError((name, source))
            info = ZipInfo(name, date_time=(2026, 11, 26, 0, 0, 0))
            info.compress_type = ZIP_DEFLATED
            info.external_attr = 0o100644 << 16
            archive.writestr(info, source.read_bytes(), compresslevel=4)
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


def current_media():
    manifest = json.loads((MARKET / "trailers/sources.json").read_text(encoding="utf8"))
    screens_version = json.loads((MARKET / "screenshots/sources.json").read_text(encoding="utf8"))["version"]
    if manifest["version"] != screens_version or screens_version not in {"0.9.1", "0.10.0","0.10.1"}:
        raise ValueError("Recreate the station trailer with tools/marketing/video.py.")
    verify_screens()
    trailers, gameplay, screens, posters = {}, {}, {}, {}
    for lang in LANGS:
        trailers[f"video/trailer-{lang}.mp4"] = (
            MARKET / "website/media" / lang / "trailer.mp4"
        )
        gameplay[f"video/gameplay-{lang}.mp4"] = (
            BUILD / "media" / f"VOLLEYWAKE-gameplay-{lang}.mp4"
        )
        for i in range(1, 7):
            name = f"{i:02}.png"
            screens[f"screenshots/{lang}/{name}"] = (
                MARKET / "screenshots/phone" / lang / name
            )
            posters[f"phone/{lang}/{name}"] = (
                MARKET / "store/google/phone" / lang / name
            )
    return trailers, gameplay, screens, posters


def main():
    trailers, gameplay, screens, posters = current_media()
    licenses = {
        f"licenses/{p.name}": p for p in (ROOT / "assets/fonts").glob("*-OFL.txt")
    }
    feature = tree(MARKET / "store/feature", "feature", {".png", ".svg"})
    notes = tree(MARKET / "presskit", "", {".md"})
    logos = {
        f"logos/{name}{ext}": MARKET / "brand" / (name + ext)
        for name in ("lockup-dark", "lockup-light", "mono", "symbol")
        for ext in (".svg", ".png")
    }
    listings = {
        f"listing/{lang}.md": ROOT / "docs" / f"STORE_LISTING_{lang.upper()}.md"
        for lang in LANGS
    }
    reports = [
        write(
            "PressKit", {**licenses, **notes, **logos, **feature, **screens, **trailers}
        ),
        write(
            "GooglePlay-Assets",
            {
                **licenses,
                **feature,
                **posters,
                **listings,
                "icon/play-512.png": MARKET / "icons/play-512.png",
                "ALT_TEXT.md": MARKET / "store/google/ALT_TEXT.md",
                "capture-sources.json": MARKET / "screenshots/sources.json",
            },
        ),
        write(
            "Social-Videos",
            {
                **licenses,
                **trailers,
                **gameplay,
                "capture-sources.json": MARKET / "trailers/sources.json",
                "README.md": MARKET / "trailers/README.md",
            },
        ),
    ]
    site = MARKET / "website"
    # Scope distribution to the six pages and the assets those pages use. Old private
    # archives or publisher files on a local checkout never become website downloads.
    website = {
        name: site / name
        for name in (
            "site.css",
            "site.js",
            "app-ads.txt.example",
            "index.html",
            "tr/index.html",
            "support/index.html",
            "tr/support/index.html",
            "privacy/index.html",
            "tr/privacy/index.html",
            "support/feedback.txt",
            "tr/support/feedback.txt",
            "media/logo.svg",
            "media/symbol.svg",
            "media/key-art.svg",
        )
    }
    website.update(tree(site / "fonts", "fonts", {".txt", ".woff2"}))
    for lang in LANGS:
        for file in [
            "poster.webp",
            "trailer.mp4",
            *(f"{i:02}.webp" for i in range(1, 7)),
        ]:
            key = f"media/{lang}/{file}"
            website[key] = site / key
    reports.append(write("Website", website))
    preview = tree(MARKET / "preview", "marketing/preview", {".html", ".css", ".js"})
    for key, path in website.items():
        if key.startswith(("media/", "fonts/")):
            preview["marketing/website/" + key] = path
    for key, path in posters.items():
        preview["marketing/store/google/" + key] = path
    reports.append(
        write(
            "Brand-Concepts",
            {
                **preview,
                **tree(
                    MARKET / "brand", "marketing/brand", {".svg", ".png", ".md", ".txt"}
                ),
                **tree(
                    MARKET / "icons",
                    "marketing/icons",
                    {".svg", ".png", ".json", ".xml"},
                ),
            },
        )
    )
    (DIST / "packages.json").write_text(
        json.dumps(reports, indent=2) + "\n", encoding="utf8"
    )


if __name__ == "__main__":
    main()
