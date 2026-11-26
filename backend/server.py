"""Local verifier and settlement worker. Run python -m backend.server --help."""

import argparse
import json
import os
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from cryptography.fernet import Fernet
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import rsa

from .ledger import Ledger
from .play import PACKAGE, GooglePlay, StoreError


class Offline:
    def lookup(self, _token):
        raise StoreError("platform_unavailable", 503)

    def voids(self, _start, _end):
        raise StoreError("platform_unavailable", 503)

    def finalize(self, *_args):
        raise StoreError("platform_unavailable", 503)


def initialize(target):
    target.mkdir(parents=True, exist_ok=True)
    key = rsa.generate_private_key(public_exponent=65537, key_size=3072)
    # Exclusive creation avoids silently severing trust or orphaning the outbox.
    with (target / "verifier.private").open("xb") as out:
        out.write(
            key.private_bytes(
                serialization.Encoding.PEM,
                serialization.PrivateFormat.PKCS8,
                serialization.NoEncryption(),
            )
        )
    with (target / "outbox.key").open("xb") as out:
        out.write(Fernet.generate_key())
    (target / "verifier-public.pem").write_bytes(
        key.public_key().public_bytes(
            serialization.Encoding.PEM, serialization.PublicFormat.SubjectPublicKeyInfo
        )
    )
    for f in ("verifier.private", "outbox.key"):
        os.chmod(target / f, 0o600)


def handler(ledger):
    class API(BaseHTTPRequestHandler):
        server_version = "Volleywake"

        def log_message(self, *args):
            pass  # Never collect purchase tokens, recovery codes, URLs or client addresses.

        def do_POST(self):
            try:
                raw = self.headers.get("Content-Length", "")
                if not raw.isdecimal() or not 1 <= int(raw) <= 20000:
                    raise StoreError("invalid_length", 413)
                if self.headers.get_content_type() != "application/json":
                    raise StoreError("json_required", 415)
                body = json.loads(self.rfile.read(int(raw)))
                if not isinstance(body, dict):
                    raise StoreError("invalid_json")
                if self.path == "/v1/create":
                    result = ledger.session(body.get("device"))
                elif self.path == "/v1/recover":
                    if not body.get("recovery"):
                        raise StoreError("invalid_recovery", 403)
                    result = ledger.session(body.get("device"), body["recovery"])
                else:
                    header = self.headers.get("Authorization", "")
                    if not header.startswith("Bearer ") or len(header) > 160:
                        raise StoreError("unauthorized", 401)
                    owner, device = ledger.authenticate(header[7:])
                    state = "Ready"
                    if self.path == "/v1/verify":
                        state = ledger.verify(
                            owner, body.get("product"), body.get("token")
                        )
                    elif self.path == "/v1/confirm-backup":
                        ledger.confirm_backup(owner, body.get("recovery"))
                    elif self.path == "/v1/spend":
                        state = ledger.spend(
                            owner, body.get("item"), body.get("request")
                        )
                    elif self.path == "/v1/delete-access":
                        if body.get("confirm") != owner:
                            raise StoreError("confirmation_required")
                        ledger.erase_access(owner)
                        self.reply(200, {"state": "Deleted"})
                        return
                    elif self.path != "/v1/wallet":
                        raise StoreError("unknown_route", 404)
                    result = {"state": state, "wallet": ledger.snapshot(owner, device)}
                self.reply(200, result)
            except StoreError as exc:
                self.reply(exc.status, {"error": exc.state})
            except (ValueError, UnicodeError, TypeError):
                self.reply(400, {"error": "invalid_request"})
            except Exception:  # noqa: BLE001 - HTTP responses must not reveal provider details.
                self.reply(503, {"error": "temporarily_unavailable"})

        def reply(self, status, data):
            payload = json.dumps(data, separators=(",", ":")).encode()
            self.send_response(status)
            self.send_header("Content-Type", "application/json")
            self.send_header("Cache-Control", "no-store")
            self.send_header("Content-Length", str(len(payload)))
            self.end_headers()
            self.wfile.write(payload)

    return API


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=["init", "serve", "reconcile", "worker"])
    parser.add_argument("--data", type=Path, default=Path("build/phase-8a/verifier"))
    parser.add_argument(
        "--platform", choices=["offline", "play-license"], default="offline"
    )
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()
    if args.command == "init":
        initialize(args.data)
        return
    signing = serialization.load_pem_private_key(
        (args.data / "verifier.private").read_bytes(), password=None
    )
    platform = GooglePlay() if args.platform == "play-license" else Offline()
    ledger = Ledger(
        args.data / "ledger.sqlite3",
        (args.data / "outbox.key").read_bytes(),
        signing,
        platform,
        PACKAGE,
    )
    if args.command == "serve":
        ThreadingHTTPServer(("127.0.0.1", args.port), handler(ledger)).serve_forever()
    elif args.command == "worker":
        while True:
            try:
                ledger.reconcile()
            except StoreError as exc:
                print(exc.state, flush=True)
            time.sleep(60)
    else:
        ledger.reconcile()


if __name__ == "__main__":
    main()
