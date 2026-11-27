"""Compare six release artifacts across independent Godot exports, excluding Android signatures."""

import argparse
import hashlib
import json
import re
import struct
import zipfile
import zlib
from pathlib import Path

FILES = [
    "windows/VOLLEYWAKE.exe",
    *[
        "android/VOLLEYWAKE-" + n
        for n in (
            "research-debug.apk",
            "monetization-test.apk",
            "verification-release.apk",
            "verification-release.aab",
            "production-local.aab",
        )
    ],
]
SIGNATURE = re.compile(r"^META-INF/(?:MANIFEST\.MF|[^/]+\.(?:RSA|DSA|EC|SF))$", re.I)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def android(path):
    with zipfile.ZipFile(path) as z:
        content = {
            i.filename: digest(z.read(i))
            for i in z.infolist()
            if not SIGNATURE.fullmatch(i.filename)
        }
    return content


def windows(path):
    data = path.read_bytes()
    if data[-4:] != b"GDPC":
        raise ValueError("Embedded Godot pack is missing")
    length = struct.unpack_from("<Q", data, len(data) - 12)[0]
    offset = len(data) - 12 - length
    if data[offset : offset + 4] != b"GDPC":
        raise ValueError("Invalid Godot pack offset")
    return {
        "Windows launcher": digest(data[:offset]),
        "Embedded game pack": digest(data[offset:]),
    }


def dex_checksum_marker_only(first, second, entry):
    """Recognize D8's ClassesChecksum table. Every other DEX byte must match."""

    def inspect(path):
        with zipfile.ZipFile(path) as z:
            data = z.read(entry)
        if (
            not data.startswith(b"dex\n")
            or hashlib.sha1(data[32:]).digest() != data[12:32]
        ):
            return None
        if zlib.adler32(data[12:]) != struct.unpack_from("<I", data, 8)[0]:
            return None
        marker = re.search(rb'~~~(\{"L[^\x00{}]+\})\x00', data)
        if not marker:
            return None
        try:
            table = json.loads(marker.group(1))
        except ValueError:
            return None
        if not table or any(
            not re.fullmatch(r"L[^;]+;", name)
            or not isinstance(value, str)
            or not re.fullmatch(r"-?[0-9a-f]+", value)
            for name, value in table.items()
        ):
            return None
        return (
            data[:8],
            data[32 : marker.start()],
            tuple(sorted(table)),
            data[marker.end() :],
        )

    left = inspect(first)
    return left is not None and left == inspect(second)


def compare(first, second):
    results = []
    for name in FILES:
        a, b = first / name, second / name
        payload = windows if a.suffix == ".exe" else android
        left, right = payload(a), payload(b)
        different = sorted(
            n for n in left.keys() | right.keys() if left.get(n) != right.get(n)
        )
        markers = [
            n
            for n in different
            if n.endswith(".dex") and dex_checksum_marker_only(a, b, n)
        ]
        results.append(
            {
                "file": name,
                "first_sha256": digest(a.read_bytes()),
                "second_sha256": digest(b.read_bytes()),
                "compared_entries": len(left),
                "different_entries": different,
                "dex_checksum_metadata_only": markers,
            }
        )
    return results


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("first", type=Path)
    parser.add_argument("second", type=Path)
    parser.add_argument("--report", type=Path, required=True)
    parser.add_argument(
        "--strict",
        action="store_true",
        help="Also fail on D8 class checksum metadata differences",
    )
    args = parser.parse_args()
    result = compare(args.first, args.second)
    args.report.write_text(json.dumps(result, indent=2) + "\n", encoding="utf8")
    for row in result:
        print(row["file"], row["compared_entries"], row["different_entries"])
    raise SystemExit(
        any(
            set(r["different_entries"])
            - set([] if args.strict else r["dex_checksum_metadata_only"])
            for r in result
        )
    )
