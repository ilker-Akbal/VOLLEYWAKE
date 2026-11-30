"""Supply the missing arm64 Simulator code in Godot 4.7.2's official iOS template."""

import argparse
import os
import plistlib
import shutil
import subprocess
import tempfile
from pathlib import Path

from prepare_headers import checkout

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / "build/ios-cache"
NATIVE = CACHE / "simulator-arm64/libgodot.a"


def inspect_native(archive):
    archs = subprocess.check_output(["xcrun", "lipo", "-archs", archive], text=True).split()
    if archs != ["arm64"]:
        raise RuntimeError("Cached Godot Simulator library must be thin arm64")
    members = subprocess.check_output(["xcrun", "ar", "-t", archive], text=True).splitlines()
    entry = next(n for n in members if n.startswith("app.") and n.endswith(".simulator.o"))
    with tempfile.TemporaryDirectory() as tmp:
        obj = Path(tmp) / "entry.o"
        with obj.open("wb") as out:
            subprocess.run(["xcrun", "ar", "-p", archive, entry], stdout=out, check=True)
        metadata = subprocess.check_output(["xcrun", "vtool", "-show-build", obj], text=True)
    if not any(line.split() == ["platform", "IOSSIMULATOR"] for line in metadata.splitlines()):
        raise RuntimeError("The cached Godot entry is not an iOS Simulator object")


def prepare_native():
    if not NATIVE.is_file():
        source = checkout(CACHE)
        name = "libgodot.ios.template_debug.arm64.simulator.a"
        subprocess.run([
            "scons", "platform=ios", "target=template_debug", "arch=arm64", "simulator=yes",
            "vulkan=no", "metal=no", "optimize=none", "debug_symbols=no", "lto=none",
            "-j" + str(min(3, os.cpu_count() or 2)), "bin/" + name,
        ], cwd=source, check=True)
        result = source / "bin" / name
        inspect_native(result)
        NATIVE.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(result, NATIVE)
    else:
        inspect_native(NATIVE)
    return NATIVE


def supply(framework):
    info = plistlib.loads((framework / "Info.plist").read_bytes())
    sim = next(lib for lib in info["AvailableLibraries"]
               if lib["SupportedPlatform"] == "ios" and lib.get("SupportedPlatformVariant") == "simulator")
    lib = framework / sim["LibraryIdentifier"] / sim["LibraryPath"]
    archs = subprocess.check_output(["xcrun", "lipo", "-archs", lib], text=True).split()
    if "arm64" in archs:
        return
    if archs != ["x86_64"] or "arm64" not in sim["SupportedArchitectures"]:
        raise RuntimeError("Unrecognized official Godot Simulator slice")
    native = prepare_native()
    universal = lib.with_suffix(".universal.a")
    subprocess.run(["xcrun", "lipo", "-create", lib, native, "-output", universal], check=True)
    subprocess.run(["xcrun", "lipo", universal, "-verify_arch", "arm64", "x86_64"], check=True)
    os.replace(universal, lib)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--prepare", action="store_true", required=True)
    parser.parse_args()
    prepare_native()
