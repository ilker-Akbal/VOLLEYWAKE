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
import stat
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
PROFILE_DIRECTORIES = (
    "Library/Developer/Xcode/UserData/Provisioning Profiles",
    "Library/MobileDevice/Provisioning Profiles",
)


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


def config_for(settings, team, number, *, app_store_candidate=False, ads_att=False):
    if not re.fullmatch(r"[1-9][0-9]{1,3}", number):
        raise ValueError("Build number must be an integer from 14 to 9999")
    cfg = json.loads(settings)
    services = os.getenv("IOS_RELEASE_SERVICES_JSON")
    if services:
        overrides = json.loads(services)
        allowed = {"enable_ads", "enable_billing", "uses_tracking", "tracking_domains",
                   "privacy_url", "support_email", "admob", "cloud_transactions"}
        if set(overrides) - {"support_url","sandbox_checkout_only"} != allowed or type(overrides["cloud_transactions"]) is not bool or overrides.get("sandbox_checkout_only", True) is not True:
            raise ValueError("Invalid services configuration for this release")
        if overrides["enable_billing"] and not overrides["cloud_transactions"]:
            raise ValueError("Store checkout requires the deployed transaction service")
        cfg.update(overrides)
    if app_store_candidate and not (services and cfg.get("enable_billing") and cfg.get("cloud_transactions")):
        raise ValueError("App Store candidate requires the publisher's verified transaction service")
    if ads_att:
        if not app_store_candidate or not cfg.get("enable_ads"):
            raise ValueError("ATT requires an App Store candidate with iOS ads enabled")
        cfg["uses_tracking"] = True
        # Both hosts are used by the pinned GoogleMobileAds iOS binary and
        # documented by Google for ad conversion measurement.
        cfg["tracking_domains"] = sorted({
            *cfg.get("tracking_domains", []),
            "googleads.g.doubleclick.net",
            "pagead2.googlesyndication.com",
        })
    # This manual job may lift the client restriction. Both server gates are independent.
    cfg.update(team_id=team, build_number=int(number), sandbox_checkout_only=not app_store_candidate)
    inputs(cfg, "distribution")
    return cfg


def profile_id(profile, cfg):
    team = cfg["team_id"]
    ent = profile["Entitlements"]
    if os.getenv("IOS_FIREBASE_CONFIG_B64") and "Default" not in ent.get("com.apple.developer.applesignin", []):
        raise ValueError("Distribution profile must authorize Sign in with Apple")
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


def profile_name(profile):
    name = profile.get("Name")
    if not isinstance(name, str) or not name.strip() or any(c in name for c in "\0\r\n"):
        raise ValueError("The provisioning profile has no usable Name")
    return name


def runner_profile_directories():
    from pwd import getpwuid

    effective_home = Path(getpwuid(os.geteuid()).pw_dir).resolve()
    environment_home = Path.home().resolve()
    print(f"Xcode user home: {effective_home}; HOME: {environment_home}", flush=True)
    homes = dict.fromkeys((effective_home, environment_home))
    return [home / directory for home in homes for directory in PROFILE_DIRECTORIES]


def install_profile(payload, identifier, directories, state, state_path):
    for directory in directories:
        directory.mkdir(parents=True, exist_ok=True)
        installed = directory / (identifier + ".mobileprovision")
        try:
            handle = installed.open("xb")
        except FileExistsError:
            if installed.is_symlink() or installed.read_bytes() != payload:
                raise ValueError("A different profile already occupies the validated UUID path")
        else:
            with handle:
                state.setdefault("created_profiles", []).append(str(installed))
                state_path.write_text(json.dumps(state))
                handle.write(payload)
            installed.chmod(0o600)
        attributes = installed.stat()
        if not stat.S_ISREG(attributes.st_mode) or not os.access(installed, os.R_OK):
            raise ValueError("The installed provisioning profile is unreadable")
        if installed.read_bytes() != payload:
            raise ValueError("The installed provisioning profile differs from the validated data")
        print(f"Verified profile copy in {directory} (mode {stat.S_IMODE(attributes.st_mode):04o})", flush=True)


def cleanup(work):
    if not work.exists():
        return
    try:
        state_path = work / "restore.json"
        if state_path.exists():
            state = json.loads(state_path.read_text())
            for installed in state.get("created_profiles", ()):
                Path(installed).unlink(missing_ok=True)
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


def report_tool_errors(output, private_values):
    for value in sorted(set(private_values), key=len, reverse=True):
        if value:
            output = re.sub(re.escape(value), "[redacted]", output, flags=re.IGNORECASE)
    diagnostics = [line for line in output.splitlines()
                   if re.search(r"\berror:|\bError Domain=|ValueError:|RuntimeError:|ARCHIVE FAILED|EXPORT FAILED", line)]
    for line in diagnostics[-15:]:
        print(line, flush=True)


def run_signing_tool(label, command, private_values):
    job = subprocess.run([str(arg) for arg in command], stdout=subprocess.PIPE,
                         stderr=subprocess.STDOUT, text=True, errors="replace")
    if job.returncode:
        report_tool_errors(job.stdout, private_values)
        raise RuntimeError(f"{label} failed (exit {job.returncode})")
    print(f"{label} succeeded", flush=True)


def archive_project(command, archive, cfg, uuid_value, name, identity, private_values):
    # Xcode documents both specifiers. Try the name from the CMS payload first.
    # Retry only a profile lookup failure, selecting the very same profile by UUID.
    for selector, value in (("Name", name), ("UUID", uuid_value)):
        selected = [*command, "PROVISIONING_PROFILE_SPECIFIER=" + value]
        rows = json.loads(call("Read effective Xcode signing settings",
                               [*selected, "-showBuildSettings", "-json"], private=True))
        apps = [r["buildSettings"] for r in rows if r["buildSettings"].get("WRAPPER_EXTENSION") == "app"]
        expected = {"CODE_SIGN_STYLE": "Manual", "CODE_SIGNING_ALLOWED": "YES",
                    "DEVELOPMENT_TEAM": cfg["team_id"], "PRODUCT_BUNDLE_IDENTIFIER": cfg["bundle_id"],
                    "CODE_SIGN_IDENTITY": identity, "PROVISIONING_PROFILE_SPECIFIER": value}
        if len(apps) != 1:
            raise ValueError("Expected one effective iOS application target")
        mismatches = [key for key, expected_value in expected.items() if apps[0].get(key) != expected_value]
        if mismatches:
            raise ValueError("Unexpected effective Xcode signing settings: " + ", ".join(mismatches))
        print(f"Xcode effective manual signing matches the selected certificate and profile {selector}", flush=True)
        job = subprocess.run([*selected, "-archivePath", str(archive), "-quiet", "archive"],
                             stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        if job.returncode == 0:
            print(f"Xcode signed archive succeeded using the validated profile {selector}", flush=True)
            return value
        report_tool_errors(job.stdout, private_values)
        if selector != "Name" or not re.search(r"No (?:profiles? for|profile matching)", job.stdout, re.I):
            raise RuntimeError(f"Xcode archive failed (exit {job.returncode})")
    raise RuntimeError("Xcode could not resolve the validated distribution profile")


def verify_signed_app(app, cfg, identifier, identity, work, label):
    info = plistlib.loads((app / "Info.plist").read_bytes())
    embedded = plistlib.loads(call(f"Read {label} provisioning profile",
                                  ["security", "cms", "-D", "-i", app / "embedded.mobileprovision"], private=True))
    if (profile_id(embedded, cfg) != identifier or info["CFBundleIdentifier"] != cfg["bundle_id"]
            or info["CFBundleShortVersionString"] != "1.0.0" or info["CFBundleVersion"] != str(cfg["build_number"])):
        raise ValueError(f"{label} application provenance mismatch")
    if os.getenv("IOS_FIREBASE_CONFIG_B64"):
        signed = plistlib.loads(call(f"Read {label} signed entitlements",
                                     ["codesign", "--display", "--entitlements", "-", "--xml", app], private=True))
        if ("Default" not in signed.get("com.apple.developer.applesignin", [])
                or signed.get("application-identifier") != embedded["Entitlements"]["application-identifier"]
                or signed.get("com.apple.developer.team-identifier") != cfg["team_id"]):
            raise ValueError(f"{label} signature must grant Sign in with Apple to the exact publisher app")
    certificates = work / (label + "-signing-certificates")
    certificates.mkdir()
    call(f"Read {label} signature certificate",
         ["codesign", "--display", "--extract-certificates", app], private=True, cwd=certificates)
    if hashlib.sha1((certificates / "codesign0").read_bytes()).hexdigest().upper() != identity:
        raise ValueError(f"{label} does not use the validated Apple Distribution certificate")
    print(f"{label} embeds the validated profile and uses the expected signing certificate", flush=True)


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
    cfg = config_for(
        values["IOS_PUBLISHER_CONFIG"], values["IOS_TEAM_ID"], number,
        app_store_candidate=os.getenv("APP_STORE_CANDIDATE") == "true",
        ads_att=os.getenv("ADS_ATT") == "true",
    )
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
    name = profile_name(profile)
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
    print("CMS payload, profile UUID and Name, team, bundle, expiry and certificate match verified", flush=True)
    install_profile(raw_profile.read_bytes(), identifier, runner_profile_directories(), state, state_path)
    cfg.update(signing_profile_name=name, signing_certificate=identity)
    cfg_path = work / "publisher.json"
    cfg_path.write_text(json.dumps(cfg))
    project = work / "project"
    ad_units = cfg.get("admob", {}).values() if cfg["enable_ads"] else ()
    private_values = (cfg["team_id"], cfg["bundle_id"], cfg["privacy_url"], cfg["support_email"],
                      identifier, name, identity, *ad_units)
    run_signing_tool("Prepare signed project", ["bash", ROOT / "tools/build-ios.sh", "--mode", "distribution",
                                                "--config", cfg_path, "--output", project, "--project-only"],
                     private_values)
    project_file = project / "VOLLEYWAKE.xcodeproj"
    schemes = list((project_file / "xcshareddata/xcschemes").glob("*.xcscheme"))
    # Godot also ships a scheme. configure.rb records the application scheme it actually configured.
    scheme = (project / "volley-scheme.txt").read_text().strip()
    if not any(p.stem == scheme for p in schemes):
        raise RuntimeError("Configured distribution scheme is missing")
    archive = work / "VOLLEYWAKE.xcarchive"
    derived = project / "DerivedData"
    command = ["xcodebuild", "-project", str(project_file), "-scheme", scheme, "-configuration", "Release",
               "-destination", "generic/platform=iOS", "-derivedDataPath", str(derived)]
    selector = archive_project(command, archive, cfg, identifier, name, identity, private_values)
    applications = list((archive / "Products/Applications").glob("*.app"))
    if len(applications) != 1:
        raise ValueError("Expected one archived application")
    verify_signed_app(applications[0], cfg, identifier, identity, work, "Archive")
    run_signing_tool("Archive and privacy audit", [sys.executable, IOS / "audit_archive.py", archive,
                                                  "--config", cfg_path, "--packages",
                                                  derived / "SourcePackages/artifacts"], private_values)
    options = {"method": "app-store-connect", "destination": "export", "signingStyle": "manual",
               "teamID": cfg["team_id"], "signingCertificate": identity,
               "provisioningProfiles": {cfg["bundle_id"]: selector},
               "manageAppVersionAndBuildNumber": False}
    options_path = work / "ExportOptions.plist"
    options_path.write_bytes(plistlib.dumps(options))
    export = work / "export"
    run_signing_tool("Export signed IPA", ["xcodebuild", "-exportArchive", "-archivePath", archive,
                                          "-exportOptionsPlist", options_path, "-exportPath", export], private_values)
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
    verify_signed_app(app, cfg, identifier, identity, work, "IPA")
    deliver(ipas[0], keydir, key_id, issuer)
    digest = hashlib.sha256(ipas[0].read_bytes()).hexdigest()
    delivery = Path(os.environ["RUNNER_TEMP"]) / "volley-delivery"
    delivery.mkdir(mode=0o700, exist_ok=True)
    shutil.copyfile(ipas[0], delivery / f"VOLLEYWAKE-1.0.0-{number}.ipa")
    print(f"App Store Connect accepted VOLLEYWAKE 1.0.0 ({number}) for processing", flush=True)
    print(f"Signed IPA SHA-256: {digest}", flush=True)
    with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as report:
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
