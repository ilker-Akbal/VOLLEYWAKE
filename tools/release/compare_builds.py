"""Compare six release artifacts across independent Godot exports, excluding Android signatures."""
import argparse
import hashlib
import json
import re
import struct
import zipfile
from pathlib import Path

FILES = ["windows/VOLLEYWAKE.exe", *["android/VOLLEYWAKE-" + n for n in
         ("research-debug.apk","monetization-test.apk","verification-release.apk","verification-release.aab","production-local.aab")]]
SIGNATURE = re.compile(r"^META-INF/(?:MANIFEST\.MF|[^/]+\.(?:RSA|DSA|EC|SF))$", re.I)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def android(path):
    with zipfile.ZipFile(path) as z:
        content = {i.filename: digest(z.read(i)) for i in z.infolist() if not SIGNATURE.fullmatch(i.filename)}
    return content


def windows(path):
    data = path.read_bytes()
    if data[-4:] != b"GDPC":
        raise ValueError("Embedded Godot pack is missing")
    length = struct.unpack_from("<Q", data, len(data)-12)[0]
    offset = len(data)-12-length
    if data[offset:offset+4] != b"GDPC":
        raise ValueError("Invalid Godot pack offset")
    return {"Windows launcher": digest(data[:offset]), "Embedded game pack": digest(data[offset:])}


def compare(first, second):
    results = []
    for name in FILES:
        a, b = first/name, second/name
        payload = windows if a.suffix == ".exe" else android
        left, right = payload(a), payload(b)
        different = sorted(n for n in left.keys() | right.keys() if left.get(n) != right.get(n))
        results.append({"file":name, "first_sha256":digest(a.read_bytes()), "second_sha256":digest(b.read_bytes()),
                        "compared_entries": len(left), "different_entries":different})
    return results


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("first",type=Path)
    parser.add_argument("second",type=Path)
    parser.add_argument("--report",type=Path,required=True)
    args=parser.parse_args()
    result=compare(args.first,args.second)
    args.report.write_text(json.dumps(result,indent=2)+"\n",encoding="utf8")
    for row in result:
        print(row["file"], row["compared_entries"], row["different_entries"])
    raise SystemExit(any(r["different_entries"] for r in result))
