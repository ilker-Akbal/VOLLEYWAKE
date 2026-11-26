"""Place JAR signing metadata first in AABs and verify both JDK readers before replacing."""

import argparse
import os
import re
import shutil
import subprocess
import tempfile
import zipfile
from pathlib import Path


def order(info):
    name = info.filename.upper()
    if name == "META-INF/MANIFEST.MF":
        return 0
    if re.fullmatch(r"META-INF/[^/]+\.SF", name):
        return 1
    if re.fullmatch(r"META-INF/[^/]+\.(RSA|EC|DSA)", name):
        return 2
    return 3


def canonicalize(path):
    if path.suffix.lower() != ".aab":
        raise ValueError("expected a signed Android App Bundle")
    with tempfile.TemporaryDirectory(dir=path.parent) as work:
        staged = Path(work) / "candidate.aab"
        with zipfile.ZipFile(path) as source, zipfile.ZipFile(staged, "w") as target:
            names = source.namelist()
            if len(names) != len(set(names)) or "META-INF/MANIFEST.MF" not in names:
                raise ValueError("invalid signed bundle directory")
            for info in sorted(source.infolist(), key=order):
                import copy

                with (
                    source.open(info) as before,
                    target.open(copy.copy(info), "w") as after,
                ):
                    shutil.copyfileobj(before, after)
        # Compare every signer and byte digest to the original, including embedded native libraries.
        subprocess.run(
            [
                "java",
                str(Path(__file__).with_name("VerifyBundle.java")),
                str(path),
                str(staged),
            ],
            check=True,
        )
        result = subprocess.check_output(
            ["jarsigner", "-J-Duser.language=en", "-verify", str(staged)], text=True
        )
        if "jar verified." not in result.lower() or "jarinputstream" in result.lower():
            raise ValueError("JDK archive verification failed")
        os.replace(staged, path)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("bundle", type=Path)
    canonicalize(p.parse_args().bundle)
