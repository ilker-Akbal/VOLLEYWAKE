"""Specialize the embedded GLES3 shader source in project-owned Godot templates."""
import argparse
import hashlib
import io
import os
import tempfile
import zipfile
from pathlib import Path

# Official Godot 4.7.2 export inputs. The shared editor installation is read-only.
TEMPLATES = {
    "android_debug.apk": "59e0073f0fa59f552684a861d8f4266b0b34b488a140d6657eac7dd70d1a0a0d",
    "android_release.apk": "6d1bb2cfa126a1b1c87e064a35b3cbd181bef0ec784dec1efd1d64dffa8be6cb",
    "godot-lib.template_debug.aar": "9cfb115e508ce98e8cf9b655927ef894cdfc2fede18a82f995842388f7754102",
    "godot-lib.template_release.aar": "8791eecfe7c96a4de2d188a0bccfe9b83b92589a5a6825847473416a990e8629",
}
ORIGINAL = b"#define MAX_GLOBAL_SHADER_UNIFORMS 256\n\0"
MOBILE = b"#define MAX_GLOBAL_SHADER_UNIFORMS  32\n\0"


def specialize(source, destination):
    expected = TEMPLATES[destination.name]
    if hashlib.sha256(source).hexdigest() != expected:
        raise ValueError("Unexpected official Godot template " + destination.name)
    # The shader is plain GLSL even inside the shipped ELF. Preserve its terminator,
    # width and all other library bytes. Android packaging/signing follows this step.
    with tempfile.NamedTemporaryFile(dir=destination.parent, delete=False) as tmp:
        temporary = Path(tmp.name)
    try:
        abis = set()
        with zipfile.ZipFile(io.BytesIO(source)) as src, zipfile.ZipFile(temporary, "w") as out:
            for member in src.infolist():
                data = src.read(member)
                if member.filename.endswith("/libgodot_android.so"):
                    if data.count(ORIGINAL) != 1 or len(ORIGINAL) != len(MOBILE):
                        raise ValueError("Unexpected shader source in " + member.filename)
                    data = data.replace(ORIGINAL, MOBILE)
                    abis.add(member.filename.split("/")[-2])
                out.writestr(member, data)
        if abis != {"armeabi-v7a", "arm64-v8a", "x86", "x86_64"}:
            raise ValueError("Incomplete Android engine template")
        os.replace(temporary, destination)
    finally:
        temporary.unlink(missing_ok=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    specialize(args.source.read_bytes(), args.destination)
