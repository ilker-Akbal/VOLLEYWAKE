"""On macOS, build a static Godot iOS plugin using the matching template compiler flags."""

import argparse
import json
import shlex
import subprocess
import tempfile
from pathlib import Path

SOURCE = Path(__file__).resolve().parent
PROJECT = SOURCE.parents[2]


def run(*args, **kwargs):
    subprocess.run([str(x) for x in args], check=True, **kwargs)


def build_slice(database, sdk, triple, output, local_store=False):
    entries = json.loads(database.read_text())
    entry = next(
        item
        for item in entries
        if item["file"].replace("\\", "/").endswith("core/config/engine.cpp")
    )
    args = entry.get("arguments") or shlex.split(entry["command"])
    compiler = next(
        i for i, value in enumerate(args) if Path(value).name in ("clang++", "clang")
    )
    args = args[compiler:]
    # Keep Godot's generated includes, defines, C++ ABI and platform flags.
    flags = []
    it = iter(args[1:])
    for arg in it:
        if arg in ("-o", "-MF", "-MT", "-MQ", "-target", "-arch", "-isysroot"):
            next(it)
        elif (
            arg not in ("-c", "-MD", "-MMD", "-MP")
            and not arg.endswith("engine.cpp")
            and not arg.startswith(
                ("-miphoneos-version-min", "-mios-simulator-version-min")
            )
        ):
            flags.append(arg)
    sdkpath = subprocess.check_output(
        ["xcrun", "--sdk", sdk, "--show-sdk-path"], text=True
    ).strip()
    output.mkdir()
    run(
        "xcrun",
        "--sdk",
        sdk,
        "clang++",
        *flags,
        "-target",
        triple,
        "-isysroot",
        sdkpath,
        "-c",
        SOURCE / "volley_store.cpp",
        "-o",
        output / "bridge.o",
        cwd=entry["directory"],
    )
    run(
        "xcrun",
        "--sdk",
        sdk,
        "swiftc",
        "-swift-version",
        "5",
        "-parse-as-library",
        "-O",
        *(["-D", "VOLLEY_XCODE_STORE"] if local_store else []),
        "-sdk",
        sdkpath,
        "-target",
        triple,
        "-module-name",
        "VolleyStoreKit",
        "-emit-object",
        SOURCE / "VolleyStore.swift",
        "-o",
        output / "store.o",
    )
    archive = output / "libVolleyStoreKit.a"
    run(
        "xcrun",
        "libtool",
        "-static",
        "-o",
        archive,
        output / "bridge.o",
        output / "store.o",
    )
    return archive


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--device-commands", required=True, type=Path)
    parser.add_argument("--simulator-commands", required=True, type=Path)
    parser.add_argument("--target", choices=("release", "debug"), required=True)
    parser.add_argument("--destination", type=Path, required=True)
    parser.add_argument("--local-store", action="store_true")
    args = parser.parse_args()
    if args.local_store and args.target != "debug":
        parser.error("Local StoreKit requires a debug template")
    dest = args.destination
    dest.mkdir(parents=True, exist_ok=True)
    product = dest / "VolleyStoreKit.xcframework"
    if product.exists():
        parser.error(
            f"Existing framework at {product}. Move it aside before rebuilding."
        )
    with tempfile.TemporaryDirectory() as work:
        work = Path(work)
        device = build_slice(
            args.device_commands,
            "iphoneos",
            "arm64-apple-ios16.0",
            work / "device",
            args.local_store,
        )
        sim = build_slice(
            args.simulator_commands,
            "iphonesimulator",
            "arm64-apple-ios16.0-simulator",
            work / "sim",
            args.local_store,
        )
        run(
            "xcodebuild",
            "-create-xcframework",
            "-library",
            device,
            "-library",
            sim,
            "-output",
            product,
        )
    (dest / "VolleyStoreKit.gdip").write_bytes(
        (SOURCE / "VolleyStoreKit.gdip").read_bytes()
    )


if __name__ == "__main__":
    main()
