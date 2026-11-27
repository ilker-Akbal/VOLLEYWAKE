"""Inspect every reachable tree name and distinct object before a private source transfer."""

import argparse
import io
import json
import re
import subprocess
import sys
import zipfile
from pathlib import PurePosixPath


def git(*args, data=None):
    return subprocess.check_output(["git", *args], input=data)


def excluded(path):
    p = PurePosixPath(path.lower())
    if any(
        part
        in {
            ".godot",
            "build",
            ".gradle",
            ".android",
            "node_modules",
            "__pycache__",
            "android-sdk",
            "ndk",
            "platform-tools",
            "cmdline-tools",
        }
        for part in p.parts
    ):
        return True
    if p.parts[0] == "playtest-data" and p.name != ".gdignore":
        return True
    if p.name.startswith(
        (".env", "profile.json", "service-account", "service_account")
    ) or p.name in {
        "local.properties",
        "export_credentials.cfg",
        "profile.json",
        "google-services.json",
        "credentials.json",
    }:
        return True
    if p.suffix in {
        ".apk",
        ".aab",
        ".exe",
        ".zip",
        ".jks",
        ".keystore",
        ".mobileprovision",
        ".provisionprofile",
        ".ipa",
        ".p7b",
        ".p12",
        ".pfx",
        ".key",
        ".pem",
        ".p8",
        ".pkcs12",
        ".private",
        ".sqlite",
        ".sqlite3",
    }:
        return True
    if p.suffix == ".csv" and (
        p.name.startswith(("session-", "qa-session-", "player-"))
        or p.name in {"events.csv", "sessions.csv"}
    ):
        return True
    return p.suffix in {".mov", ".mp4", ".webm"} and not (
        path.startswith("marketing/website/media/") and p.name == "trailer.mp4"
    )


PATTERNS = {
    "private key": rb"-----BEGIN (?:[A-Z]+ )?PRIVATE KEY-----",
    "service account": rb'"type"\s*:\s*"service_account"',
    "GitHub credential": rb"(?:gh[pousr]_[A-Za-z0-9]{32,}|github_pat_[A-Za-z0-9_]{40,})",
    "Google key": rb"AIza[0-9A-Za-z_-]{35}",
    "purchase token literal": rb'(?i)"(?:purchaseToken|purchase_token)"\s*:\s*"[A-Za-z0-9_.:-]{32,}"',
    "OAuth bearer": rb"ya29\.[a-zA-Z0-9_-]{30,}",
    "AWS cloud key": rb"(?:AKIA|ASIA)[A-Z0-9]{16}",
    "Slack token": rb"xox[baprs]-[A-Za-z0-9-]{20,}",
    "secret assignment": rb"""(?im)^\s*(?:password|client_secret|api_token|api_key|secret_access_key)\s*[:=]\s*["'][a-zA-Z0-9+/=_-]{16,}["']""",
}
DEMO_PUBLISHER = b"3940256099942544"


def signatures(data):
    hits = [key for key, pattern in PATTERNS.items() if re.search(pattern, data)]
    if any(
        x != DEMO_PUBLISHER for x in re.findall(rb"ca-app-pub-(\d{16})[~/]\d{10}", data)
    ):
        hits.append("non-demo AdMob identifier")
    return hits


def run(revision):
    commits = git("rev-list", revision).decode().split()
    paths = set()
    for commit in commits:
        paths.update(
            p.decode("utf8")
            for p in git("ls-tree", "-rz", "--name-only", commit).split(b"\0")
            if p
        )
    objects = {
        line.split(b" ", 1)[0]
        for line in git("rev-list", "--objects", revision).splitlines()
    }
    findings = []
    largest = []
    blobs = 0
    reader = subprocess.Popen(
        ["git", "cat-file", "--batch"], stdin=subprocess.PIPE, stdout=subprocess.PIPE
    )
    try:
        for oid in sorted(objects):
            reader.stdin.write(oid + b"\n")
            reader.stdin.flush()
            _, kind, length = reader.stdout.readline().split()
            size = int(length)
            data = reader.stdout.read(size)
            reader.stdout.read(1)
            if kind != b"blob":
                if kind in {b"tag", b"commit"}:
                    findings.extend(
                        {"oid": oid.decode(), "rule": k} for k in signatures(data)
                    )
                continue
            blobs += 1
            largest.append((size, oid.decode()))
            hits = signatures(data)
            if size >= 100 * 1024 * 1024:
                hits.append("100 MiB")
            if data.startswith(b"PK\x03\x04") and zipfile.is_zipfile(io.BytesIO(data)):
                with zipfile.ZipFile(io.BytesIO(data)) as z:
                    for member in z.infolist():
                        if member.file_size < 40_000_000:
                            hits.extend(signatures(z.read(member)))
            findings.extend({"oid": oid.decode(), "rule": k} for k in sorted(set(hits)))
    finally:
        reader.stdin.close()
        reader.stdout.close()
        if reader.wait():
            raise RuntimeError("git cat-file failed during the object audit")
    return {
        "revision": revision,
        "commits": len(commits),
        "paths": len(paths),
        "objects": len(objects),
        "blobs": blobs,
        "forbidden": sorted(p for p in paths if excluded(p)),
        "findings": findings,
        "largest": [
            {"bytes": n, "oid": k} for n, k in sorted(largest, reverse=True)[:8]
        ],
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("revision", default="HEAD", nargs="?")
    args = parser.parse_args()
    report = run(args.revision)
    print(json.dumps(report, indent=2))
    sys.exit(bool(report["forbidden"] or report["findings"]))
