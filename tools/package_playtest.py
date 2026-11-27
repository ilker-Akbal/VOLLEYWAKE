"""Assemble and read back the player test kit. Only the named public files may enter it."""
import argparse
import hashlib
import os
from pathlib import Path
import re
import tempfile
import zipfile


def digest(handle):
    sha = hashlib.sha256()
    for block in iter(lambda: handle.read(1024*1024), b""):
        sha.update(block)
    return sha.hexdigest()


def build(root, out):
    version = re.search(r'^config/version="([^"]+)"', (root/"project.godot").read_text(encoding="utf-8"), re.M)[1]
    dist = root/"build/phase-10/0.10.1"
    files = {"Windows/VOLLEYWAKE.exe":dist/"windows/VOLLEYWAKE.exe", "Android/VOLLEYWAKE-research-debug.apk":dist/"android/VOLLEYWAKE-research-debug.apk",
             "Lisanslar/Godot.txt":out/"Godot-LICENSES.txt"}
    for name in ("KURULUM.txt", "KATILIMCI_BILGISI.txt", "GERI_BILDIRIM.txt"):
        files[name] = root/"docs/playtest"/name
    for name in ("AndroidQA.ps1", "python.ps1", "android_qa.py"):
        files["Araclar/"+name] = root/"tools"/name
    for font in (root/"assets/fonts").glob("*-OFL.txt"):
        files["Lisanslar/"+font.name] = font
    out.mkdir(parents=True, exist_ok=True)
    destination = out/f"VOLLEYWAKE-{version}-oyuncu-testi.zip"
    with tempfile.NamedTemporaryFile(dir=out, prefix="kit-", suffix=".tmp", delete=False) as tmp:
        staging = Path(tmp.name)
    try:
        hashes = {}
        with zipfile.ZipFile(staging,"w",compression=zipfile.ZIP_DEFLATED,compresslevel=6) as archive:
            for name, path in files.items():
                with path.open("rb") as handle:
                    hashes[name] = digest(handle)
                archive.write(path, name)
            archive.writestr("SHA256SUMS.txt","".join(f"{sha}  {name}\n" for name,sha in hashes.items()))
        with zipfile.ZipFile(staging) as archive:
            for name, sha in hashes.items():
                with archive.open(name) as handle:
                    if digest(handle) != sha:
                        raise ValueError("Digest mismatch in kit: " + name)
        os.replace(staging, destination)
    finally:
        staging.unlink(missing_ok=True)
    print(destination.resolve())
    return destination


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    build(args.root,args.output)
