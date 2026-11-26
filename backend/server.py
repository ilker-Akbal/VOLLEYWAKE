"""Single-host commerce service. All secrets are read from the selected realm's directory."""

import argparse
import json
import logging
import os
import re
import tempfile
import time
from pathlib import Path

from cryptography.fernet import Fernet
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import rsa

from .api import Application, event, readiness
from .ledger import Ledger
from .play import GooglePlay, StoreError

REALMS = ("mock", "license", "production")


class ClosedPlatform:
    def __init__(self, realm):
        self.realm = realm

    def lookup(self, _token):
        raise StoreError("platform_unavailable", 503)

    def voids(self, _start, _end):
        if self.realm != "mock":
            raise StoreError("production_checkout_disabled", 503)
        return ()

    def finalize(self, *_args):
        raise StoreError("platform_unavailable", 503)


def initialize(target, realm="mock", principal=""):
    if realm not in REALMS:
        raise ValueError("unknown realm")
    if realm == "license" and not re.fullmatch(
        r"[a-z0-9.-]+@[a-z0-9-]+\.iam\.gserviceaccount\.com", principal
    ):
        raise ValueError("license service account email required")
    target.parent.mkdir(parents=True, exist_ok=True)
    if target.exists():
        raise ValueError("new secret directory required")
    with tempfile.TemporaryDirectory(dir=target.parent) as work:
        stage = Path(work) / "keys"
        stage.mkdir(mode=0o700)
        key = rsa.generate_private_key(public_exponent=65537, key_size=3072)
        (stage / "verifier.private").write_bytes(
            key.private_bytes(
                serialization.Encoding.PEM,
                serialization.PrivateFormat.PKCS8,
                serialization.NoEncryption(),
            )
        )
        (stage / "verifier-public.pem").write_bytes(
            key.public_key().public_bytes(
                serialization.Encoding.PEM,
                serialization.PublicFormat.SubjectPublicKeyInfo,
            )
        )
        (stage / "outbox.key").write_bytes(Fernet.generate_key())
        (stage / "identity.json").write_text(
            json.dumps({"realm": realm, "principal": principal}), encoding="utf8"
        )
        for path in stage.iterdir():
            path.chmod(0o600)
        stage.rename(target)


def load(data, secrets, realm, *, adopt_legacy=False, offline=False, create=False):
    if realm not in REALMS:
        raise ValueError("unknown realm")
    identity = json.loads((secrets / "identity.json").read_bytes())
    if identity["realm"] != realm:
        raise ValueError("wrong secret realm")
    if not create and not (data / "ledger.sqlite3").is_file():
        raise ValueError("ledger missing; provision or restore explicitly")
    signing = serialization.load_pem_private_key(
        (secrets / "verifier.private").read_bytes(), password=None
    )
    public = signing.public_key().public_bytes(
        serialization.Encoding.PEM, serialization.PublicFormat.SubjectPublicKeyInfo
    )
    if (
        public != (secrets / "verifier-public.pem").read_bytes()
        or signing.key_size < 2048
    ):
        raise ValueError("signing identity mismatch")
    platform = ClosedPlatform(realm)
    if realm == "license" and not offline:
        platform = GooglePlay(realm, secrets / "publisher.json", identity["principal"])
    data.mkdir(parents=True, exist_ok=True, mode=0o700)
    return Ledger(
        data / "ledger.sqlite3",
        (secrets / "outbox.key").read_bytes(),
        signing,
        platform,
        realm=realm,
        adopt_legacy=adopt_legacy,
    )


def reconcile(ledger):
    ledger.reconcile()
    readiness(ledger)
    event("worker_ok", realm=ledger.realm)


def main():
    os.umask(0o077)
    logging.basicConfig(level=logging.INFO, format="%(message)s")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "command",
        choices=(
            "init",
            "serve",
            "worker",
            "reconcile",
            "check",
            "adopt-legacy",
            "provision",
        ),
    )
    parser.add_argument(
        "--root",
        type=Path,
        default=Path(os.getenv("COMMERCE_ROOT", "build/phase-8b/service")),
    )
    parser.add_argument(
        "--secrets",
        type=Path,
        default=Path(os.getenv("COMMERCE_SECRETS", "build/phase-8b/keys")),
    )
    parser.add_argument(
        "--realm", choices=REALMS, default=os.getenv("COMMERCE_REALM", "mock")
    )
    parser.add_argument("--principal", default="")
    parser.add_argument("--host", choices=("127.0.0.1", "0.0.0.0"), default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()
    keys, data = args.secrets / args.realm, args.root / args.realm
    if args.command == "init":
        initialize(keys, args.realm, args.principal)
        return
    ledger = load(
        data,
        keys,
        args.realm,
        adopt_legacy=args.command == "adopt-legacy",
        create=args.command == "provision",
        offline=args.command == "provision",
    )
    if args.command == "serve":
        import uvicorn

        # Only trust Caddy's explicitly assigned private address (or localhost in standalone mode).
        proxy = os.getenv("COMMERCE_PROXY", "127.0.0.1")
        import ipaddress

        ipaddress.ip_address(proxy)
        uvicorn.run(
            Application(ledger),
            host=args.host,
            port=args.port,
            lifespan="off",
            ws="none",
            http="h11",
            access_log=False,
            log_config=None,
            server_header=False,
            forwarded_allow_ips=proxy,
            limit_concurrency=32,
            backlog=64,
            timeout_keep_alive=3,
            h11_max_incomplete_event_size=12288,
            timeout_graceful_shutdown=30,
        )
    elif args.command == "worker":
        while True:
            try:
                reconcile(ledger)
            except Exception as exc:  # noqa: BLE001 - preserve worker restart/alert boundary.
                event(
                    "worker_alert",
                    reason=exc.state
                    if isinstance(exc, StoreError)
                    else "worker_failure",
                )
            time.sleep(60)
    elif args.command == "reconcile":
        reconcile(ledger)
    elif args.command == "check":
        readiness(ledger)


if __name__ == "__main__":
    main()
