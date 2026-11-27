"""Prepare official Godot 4.7.2 generated headers and compiler flags on macOS."""

import json
import os
import shutil
import subprocess

GODOT_COMMIT = "ed1daf0bf001b61586d9930840f2f1394092c079"


def prepare(cache, target):
    source = cache / "godot"
    cache.mkdir(parents=True, exist_ok=True)
    if not source.exists():
        subprocess.run(
            [
                "git",
                "clone",
                "--depth",
                "1",
                "--branch",
                "4.7.2-stable",
                "https://github.com/godotengine/godot.git",
                source,
            ],
            check=True,
        )
    if (
        subprocess.check_output(
            ["git", "-C", source, "rev-parse", "HEAD"], text=True
        ).strip()
        != GODOT_COMMIT
    ):
        raise ValueError("The iOS binding requires the official 4.7.2 engine revision")
    result = []
    for sdk, simulator in (("device", "no"), ("simulator", "yes")):
        db = cache / (target + "-" + sdk + ".json")
        # SCons populates generated ClassDB/extension headers as well as clang's actual compile database.
        subprocess.run(
            [
                "scons",
                "platform=ios",
                "arch=arm64",
                "target=template_" + target,
                "simulator=" + simulator,
                "compiledb=yes",
                "vulkan=no",
                "-j" + str(max(1, (os.cpu_count() or 2) - 1)),
            ],
            cwd=source,
            check=True,
        )
        shutil.copyfile(source / "compile_commands.json", db)
        if not any(
            row["file"].replace("\\", "/").endswith("core/config/engine.cpp")
            for row in json.loads(db.read_text())
        ):
            raise RuntimeError("Godot compile database lacks the engine ABI flags")
        result.append(db)
    return result
