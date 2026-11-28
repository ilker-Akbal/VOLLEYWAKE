"""Manually sign, audit, export and deliver one build to App Store Connect on a hosted Mac."""

import argparse
import base64
import hashlib
import json
import os
import plistlib
import re
import secrets
import shlex
import shutil
import signal
import subprocess
import sys
import uuid
from datetime import datetime, timezone
from pathlib import Path

IOS = Path(__file__).resolve().parents[1]
ROOT = IOS.parents[1]
sys.path.insert(0, str(IOS))
from build import inputs

SECRET_NAMES = (
    "IOS_TEAM_ID", "IOS_PUBLISHER_CONFIG", "IOS_DISTRIBUTION_P12_BASE64",
    "IOS_DISTRIBUTION_P12_PASSWORD", "IOS_PROVISIONING_PROFILE_BASE64",
    "ASC_KEY_ID", "ASC_ISSUER_ID", "ASC_API_KEY_P8_BASE64",
)
PROFILE_DIR = Path.home() / "Library/Developer/Xcode/UserData/Provisioning Profiles"


def call(label, args, *, private=False, env=None, cwd=None):
    # A CalledProcessError would include command-line passwords in its traceback.
    result = subprocess.run([str(a) for a in args], env=env, cwd=cwd,
                            stdout=subprocess.PIPE if private else None,
                            stderr=subprocess.PIPE if private else None)
    if result.returncode:
        raise RuntimeError(f"{label} failed (exit {result.returncode})")
    return result.stdout


def decode(value, name):
    try:
        data = base64.b64decode("".join(value.split()), validate=True)
    except ValueError:
        raise ValueError("Invalid base64 in " + name) from None
    if not data:
        raise ValueError("Empty " + name)
    return data


def config_for(settings, team, number):
    if not re.fullmatch(r"[1-9][0-9]{1,3}", number):
        raise ValueError("Build number must be an integer from 13 to 9999")
    cfg = json.loads(settings)
    cfg.update(team_id=team, build_number=int(number))
    inputs(cfg, "distribution")
    return cfg


def profile_id(profile, cfg):
    team = cfg["team_id"]
    ent = profile["Entitlements"]
    prefixes = profile.get("ApplicationIdentifierPrefix", [])
    if (team not in profile["TeamIdentifier"] or ent.get("com.apple.developer.team-identifier") != team
            or ent.get("application-identifier") not in [p + "." + cfg["bundle_id"] for p in prefixes]
            or ent.get("get-task-allow") is not False or not ent.get("beta-reports-active")
            or "ProvisionedDevices" in profile or profile.get("ProvisionsAllDevices")
            or not profile.get("DeveloperCertificates")):
        raise ValueError("An App Store Connect distribution profile for the exact bundle and team is required")
    if profile["ExpirationDate"].replace(tzinfo=timezone.utc) <= datetime.now(timezone.utc):
        raise ValueError("Provisioning profile has expired")
    return str(uuid.UUID(profile["UUID"])).upper()


def cleanup(work):
    if not work.exists():
        return
    try:
        state_path = work / "restore.json"
        if state_path.exists():
            state = json.loads(state_path.read_text())
            if state.get("installed"):
                profile = PROFILE_DIR / (str(uuid.UUID(state["installed"])).upper() + ".mobileprovision")
                profile.unlink(missing_ok=True)
            if state.get("keychains") is not None:
                call("Restore user keychain list", ["security", "list-keychains", "-d", "user", "-s",
                                                   *state["keychains"]], private=True)
    finally:
        try:
            kc = work / "temporary.keychain-db"
            if kc.exists():
                call("Delete temporary keychain", ["security", "delete-keychain", kc], private=True)
        finally:
            shutil.rmtree(work)


def deliver(ipa, keydir, key_id, issuer):
    # Log only machine-readable Apple validation codes. The uploader output can
    # contain authenticated service responses and paths to signing material.
    result = subprocess.run([
        "xcrun", "altool", "--upload-app", "-f", str(ipa), "-t", "ios",
        "--apiKey", key_id, "--apiIssuer", issuer, "--output-format", "xml",
    ], cwd=keydir.parent, env=dict(os.environ, API_PRIVATE_KEYS_DIR=str(keydir)),
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if result.returncode:
        codes = sorted(set(re.findall(rb"\bITMS-[0-9]{4,6}\b", result.stdout)))
        detail = " (" + ", ".join(code.decode() for code in codes) + ")" if codes else ""
        raise RuntimeError(f"App Store Connect binary upload failed (exit {result.returncode}){detail}")


def upload(work, number):
    # Credentials are scoped to this process. SCons, Ruby, Xcode scripts and SwiftPM
    # receive the ordinary runner environment. altool reads its key from private_keys.
    values = {n: os.environ.pop(n, "") for n in SECRET_NAMES}
    if not all(values.values()):
        raise ValueError("Missing Actions secrets: " + ", ".join(n for n, v in values.items() if not v))
    cfg = config_for(values["IOS_PUBLISHER_CONFIG"], values["IOS_TEAM_ID"], number)
    key_id = values["ASC_KEY_ID"]
    if not re.fullmatch("[A-Z0-9]{10}", key_id):
        raise ValueError("Invalid App Store Connect team key ID")
    issuer = str(uuid.UUID(values["ASC_ISSUER_ID"]))
    p12 = work / "identity.p12"
    p12.write_bytes(decode(values["IOS_DISTRIBUTION_P12_BASE64"], "IOS_DISTRIBUTION_P12_BASE64"))
    raw_profile = work / "distribution.mobileprovision"
    raw_profile.write_bytes(decode(values["IOS_PROVISIONING_PROFILE_BASE64"], "IOS_PROVISIONING_PROFILE_BASE64"))
    keydir = work / "private_keys"
    keydir.mkdir()
    keyfile = keydir / ("AuthKey_" + key_id + ".p8")
    keyfile.write_bytes(decode(values["ASC_API_KEY_P8_BASE64"], "ASC_API_KEY_P8_BASE64"))
    call("Validate API private key", ["openssl", "pkey", "-in", keyfile, "-check", "-noout"], private=True)
    profile = plistlib.loads(call("Read signed provisioning profile",
                                  ["security", "cms", "-D", "-i", raw_profile], private=True))
    identifier = profile_id(profile, cfg)
    kc = work / "temporary.keychain-db"
    prior = shlex.split(call("Read user keychain list", ["security", "list-keychains", "-d", "user"],
                             private=True).decode())
    state = {"keychains": prior}
    state_path = work / "restore.json"
    state_path.write_text(json.dumps(state))
    password = secrets.token_urlsafe(32)
    for label, cmd in [
        ("Create", ["create-keychain", "-p", password, kc]),
        ("Set timeout", ["set-keychain-settings", "-lut", "3600", kc]),
        ("Unlock", ["unlock-keychain", "-p", password, kc]),
        ("Import distribution identity", ["import", p12, "-k", kc, "-f", "pkcs12",
                                          "-P", values["IOS_DISTRIBUTION_P12_PASSWORD"], "-T", "/usr/bin/codesign"]),
        ("Set signing access", ["set-key-partition-list", "-S", "apple-tool:,apple:,codesign:",
                                "-s", "-k", password, kc]),
        ("Activate", ["list-keychains", "-d", "user", "-s", kc, *prior]),
    ]:
        call(label, ["security", *cmd], private=True)
    p12.unlink()
    identities = call("Read signing identity", ["security", "find-identity", "-v", "-p", "codesigning", kc],
                      private=True).decode()
    available = set(re.findall(r'\b([0-9A-F]{40})\s+"Apple Distribution:', identities))
    allowed = {hashlib.sha1(cert).hexdigest().upper() for cert in profile["DeveloperCertificates"]}
    matches = available & allowed
    if len(matches) != 1:
        raise ValueError("The profile must authorize exactly one imported Apple Distribution identity")
    identity = matches.pop()
    PROFILE_DIR.mkdir(parents=True, exist_ok=True)
    installed = PROFILE_DIR / (identifier + ".mobileprovision")
    # Exclusive creation preserves any profile that predates this job.
    with installed.open("xb") as dst:
        state["installed"] = identifier
        state_path.write_text(json.dumps(state))
        dst.write(raw_profile.read_bytes())
    cfg.update(signing_profile_uuid=identifier, signing_certificate=identity)
    cfg_path = work / "publisher.json"
    cfg_path.write_text(json.dumps(cfg))
    project = work / "project"
    call("Prepare signed project", ["bash", ROOT / "tools/build-ios.sh", "--mode", "distribution",
                                    "--config", cfg_path, "--output", project, "--project-only"])
    project_file = project / "VOLLEYWAKE.xcodeproj"
    schemes = list((project_file / "xcshareddata/xcschemes").glob("*.xcscheme"))
    # Godot also ships a scheme. configure.rb records the application scheme it actually configured.
    scheme = (project / "volley-scheme.txt").read_text().strip()
    if not any(p.stem == scheme for p in schemes):
        raise RuntimeError("Configured distribution scheme is missing")
    archive = work / "VOLLEYWAKE.xcarchive"
    derived = project / "DerivedData"
    call("Xcode archive", ["xcodebuild", "-project", project_file, "-scheme", scheme, "-configuration", "Release",
                           "-destination", "generic/platform=iOS", "-derivedDataPath", derived,
                           "-archivePath", archive, "archive"])
    call("Archive and privacy audit", [sys.executable, IOS / "audit_archive.py", archive, "--config", cfg_path,
                                      "--packages", derived / "SourcePackages/artifacts"])
    options = {"method": "app-store-connect", "destination": "export", "signingStyle": "manual",
               "teamID": cfg["team_id"], "signingCertificate": identity,
               "provisioningProfiles": {cfg["bundle_id"]: identifier},
               "manageAppVersionAndBuildNumber": False}
    options_path = work / "ExportOptions.plist"
    options_path.write_bytes(plistlib.dumps(options))
    export = work / "export"
    call("Export signed IPA", ["xcodebuild", "-exportArchive", "-archivePath", archive, "-exportOptionsPlist",
                               options_path, "-exportPath", export])
    ipas = list(export.glob("*.ipa"))
    if len(ipas) != 1:
        raise ValueError("Expected one exported IPA")
    extracted = work / "inspection"
    call("Unpack exported IPA", ["ditto", "-x", "-k", ipas[0], extracted])
    apps = list((extracted / "Payload").glob("*.app"))
    if len(apps) != 1:
        raise ValueError("Expected one exported app")
    app = apps[0]
    call("Verify exported signature", ["codesign", "--verify", "--deep", "--strict", app])
    exported = plistlib.loads((app / "Info.plist").read_bytes())
    embedded = plistlib.loads(call("Read exported profile", ["security", "cms", "-D", "-i",
                                                            app / "embedded.mobileprovision"], private=True))
    if (profile_id(embedded, cfg) != identifier or exported["CFBundleIdentifier"] != cfg["bundle_id"]
            or exported["CFBundleShortVersionString"] != "1.0.0" or exported["CFBundleVersion"] != number):
        raise ValueError("Exported IPA provenance mismatch")
    deliver(ipas[0], keydir, key_id, issuer)
    with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as report:
        digest = hashlib.sha256(ipas[0].read_bytes()).hexdigest()
        report.write(f"App Store Connect accepted VOLLEYWAKE 1.0.0 ({number}) for processing.\n\n"
                     f"Signed IPA SHA-256: `{digest}`\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("upload", "cleanup"))
    args = parser.parse_args()
    os.umask(0o077)
    work = Path(os.environ["RUNNER_TEMP"]).resolve() / "volley-testflight"
    if args.action == "cleanup":
        cleanup(work)
        return
    def interrupted(*_):
        raise SystemExit("Signing job interrupted")
    signal.signal(signal.SIGTERM, interrupted)
    work.mkdir(mode=0o700)
    try:
        upload(work, os.environ.get("BUILD_NUMBER", ""))
    finally:
        cleanup(work)


if __name__ == "__main__":
    main()
