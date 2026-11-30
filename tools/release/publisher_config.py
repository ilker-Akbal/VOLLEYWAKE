"""Validate publisher input and prepare a release from the exact committed source."""

import argparse
import base64
import hashlib
import ipaddress
import json
import re
import subprocess
import sys
import zipfile
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/admob"))
from config_gate import validate as validate_ads


def validate_links(url, contact, support_url=""):
    if not re.fullmatch(r"[^\s@/?#]+@[^\s@/?#]+\.[^\s@/?#]+", contact):
        raise ValueError("Provide the publisher's support email")
    hosts = [contact.rsplit("@", 1)[1]]
    for page in ([url, support_url] if support_url else [url]):
        parsed = urlsplit(page)
        if (parsed.scheme != "https" or not parsed.hostname or "." not in parsed.hostname
                or parsed.username or parsed.password):
            raise ValueError("Provide public HTTPS publisher URLs")
        hosts.append(parsed.hostname)
    for host in hosts:
        name = host.lower().rstrip(".")
        reserved = (
            "localhost",
            "local",
            "internal",
            "invalid",
            "test",
            "example",
            "example.com",
            "example.org",
            "example.net",
        )
        if any(name == r or name.endswith("." + r) for r in reserved):
            raise ValueError("Replace the example or private publisher address")
        try:
            address = ipaddress.ip_address(name)
        except ValueError:
            continue
        if not address.is_global:
            raise ValueError("Private addresses cannot host a public publisher policy")
    return {"privacy": url, "support": support_url or "mailto:" + contact}


def validate(config, base):
    if (
        config.get("version_name") != "1.0.0"
        or type(config.get("version_code")) is not int
        or config["version_code"] != 14
    ):
        raise ValueError("Expected 1.0.0 / 14")
    if not all(type(config.get(k)) is bool for k in ("enable_ads", "enable_billing")):
        raise ValueError("Choose true or false explicitly for both commercial features")
    links = validate_links(config["privacy_url"], config["support_email"], config.get("support_url", ""))
    key = (base / config["keystore"]).resolve()
    if (
        not key.is_file()
        or not config.get("alias")
        or config["alias"].lower()
        in ("androiddebugkey", "local-verification", "splits")
    ):
        raise ValueError("Supply a persistent publisher upload key and alias")
    public = "".join(config.get("play_public_key", "").split())
    if "cloud_transactions" in config and type(config["cloud_transactions"]) is not bool:
        raise ValueError("Choose whether the transaction service is deployed")
    if config["enable_billing"]:
        from cryptography.hazmat.primitives.serialization import load_der_public_key
        from cryptography.hazmat.primitives.asymmetric.rsa import RSAPublicKey

        pk = load_der_public_key(base64.b64decode(public, validate=True))
        if not isinstance(pk, RSAPublicKey) or pk.key_size < 2048:
            raise ValueError("Invalid Play license public key")
    cfg = {
        "production": {
            "release_enabled": config["enable_ads"],
            **{
                k: config["admob"].get(k, "")
                for k in (
                    "android_app_id",
                    "android_banner_unit",
                    "android_interstitial_unit",
                    "android_rewarded_unit",
                )
            },
        }
    }
    validate_ads(cfg, "production", config["enable_ads"])
    return links, cfg, key


def stage(config_path, dest):
    config = json.loads(config_path.read_text(encoding="utf-8-sig"))
    links, ads, key = validate(config, config_path.parent)
    dest.mkdir(exist_ok=False)
    commit = subprocess.check_output(
        ["git", "-C", ROOT, "rev-parse", "HEAD"], text=True
    ).strip()
    archive = dest / "source.zip"
    subprocess.run(
        ["git", "-C", ROOT, "archive", "--format=zip", "--output", archive, commit],
        check=True,
    )
    project = dest / "source"
    with zipfile.ZipFile(archive) as zipped:
        zipped.extractall(project)
    if 'config/version="1.0.0"' not in (project / "project.godot").read_text():
        raise ValueError("Commit does not contain the release version")
    (project / "resources/store/publisher_links.json").write_text(
        json.dumps(links), encoding="utf8"
    )
    (dest / "ads.json").write_text(json.dumps(ads), encoding="utf8")
    (dest / "inputs.json").write_text(
        json.dumps({"keystore": str(key), "commit": commit}), encoding="utf8"
    )


def signer(bundle, keystore, alias):
    keytool = ["keytool", "-J-Duser.language=en"]

    def certificate(args):
        output = subprocess.check_output(keytool + args)
        cert = re.search(
            rb"-----BEGIN CERTIFICATE-----\s*(.*?)-----END CERTIFICATE-----",
            output,
            re.S,
        )
        if not cert:
            raise ValueError("Certificate missing")
        return base64.b64decode(cert[1])

    signed = certificate(["-printcert", "-jarfile", str(bundle), "-rfc"])
    expected = certificate(
        [
            "-exportcert",
            "-keystore",
            str(keystore),
            "-alias",
            alias,
            "-storepass:env",
            "GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD",
            "-rfc",
        ]
    )
    if signed != expected:
        raise ValueError("Bundle signer differs from the publisher upload certificate")
    from cryptography import x509

    subject = x509.load_der_x509_certificate(signed).subject.rfc4514_string().lower()
    if any(
        name in subject
        for name in ("android debug", "local verification", "local splits")
    ):
        raise ValueError("Test certificate cannot sign a publisher release")
    print("Upload certificate SHA-256", hashlib.sha256(signed).hexdigest())


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    cmd = parser.add_subparsers(dest="cmd", required=True)
    build = cmd.add_parser("stage")
    build.add_argument("config", type=Path)
    build.add_argument("dest", type=Path)
    check = cmd.add_parser("signer")
    check.add_argument("bundle", type=Path)
    check.add_argument("keystore", type=Path)
    check.add_argument("alias")
    args = parser.parse_args()
    if args.cmd == "stage":
        stage(args.config.resolve(), args.dest)
    else:
        signer(args.bundle, args.keystore, args.alias)
