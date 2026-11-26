"""Pinned Windows movie tools from the distributor listed by FFmpeg."""

import hashlib
import shutil
import tempfile
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BUILD = ROOT / "build/phase-7"
BIN = BUILD / "ffmpeg-8.0.1"
URL = "https://github.com/GyanD/codexffmpeg/releases/download/8.0.1/ffmpeg-8.0.1-essentials_build.zip"
SHA256 = "e2aaeaa0fdbc397d4794828086424d4aaa2102cef1fb6874f6ffd29c0b88b673"


def ensure():
    names = ("ffmpeg.exe", "ffprobe.exe")
    if all((BIN / name).is_file() for name in names):
        return tuple(BIN / name for name in names)
    BIN.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=BIN) as temp:
        archive = Path(temp) / "package.zip"
        urllib.request.urlretrieve(URL, archive)
        digest = hashlib.sha256()
        with archive.open("rb") as source:
            for block in iter(lambda: source.read(1048576), b""):
                digest.update(block)
        if digest.hexdigest() != SHA256:
            raise ValueError("FFmpeg release checksum mismatch")
        with zipfile.ZipFile(archive) as package:
            for name in names:
                (member,) = [
                    n for n in package.namelist() if n.endswith("/bin/" + name)
                ]
                destination = Path(temp) / name
                with package.open(member) as source, destination.open("wb") as target:
                    shutil.copyfileobj(source, target)
                destination.replace(BIN / name)
    return tuple(BIN / name for name in names)


if __name__ == "__main__":
    print(*ensure(), sep="\n")
