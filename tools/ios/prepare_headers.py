"""Build the native bridge's transitive Godot headers with the official template ABI."""

import json
import shlex
import subprocess

GODOT_COMMIT = "ed1daf0bf001b61586d9930840f2f1394092c079"


def checkout(cache):
    source = cache / "godot"
    cache.mkdir(parents=True, exist_ok=True)
    if not source.exists():
        subprocess.run(
            ["git", "clone", "--depth", "1", "--branch", "4.7.2-stable",
             "https://github.com/godotengine/godot.git", source], check=True,
        )
    head = subprocess.check_output(["git", "-C", source, "rev-parse", "HEAD"], text=True).strip()
    if head != GODOT_COMMIT:
        raise ValueError("The iOS binding requires the official 4.7.2 engine revision")
    return source


def prepare(cache, target):
    source = checkout(cache)
    result = []
    for sdk, simulator in (("device", "no"), ("simulator", "yes")):
        db = cache / (target + "-" + sdk + ".json")
        command = [
            "scons", "platform=ios", "arch=arm64", "target=template_" + target,
            "simulator=" + simulator, "compiledb=yes", "vulkan=no",
            "cache_path=" + str(cache / "scons-objects"),
        ]
        subprocess.run([*command, "compiledb_gen_only=yes"], cwd=source, check=True)
        entries = json.loads((source / "compile_commands.json").read_text())
        entry = next(r for r in entries if r["file"].replace("\\", "/").endswith("core/config/engine.cpp"))
        args = entry.get("arguments") or shlex.split(entry["command"])
        output = entry.get("output") or args[args.index("-o") + 1]
        # The bridge also includes class_db.h, which directly needs disabled_classes.gen.h.
        # Both full engine slices are already shipped in the official ios.zip.
        subprocess.run([*command, "core/disabled_classes.gen.h", output], cwd=source, check=True)
        db.write_text(json.dumps([entry]), encoding="utf-8")
        result.append(db)
    return result
