"""Run a real Godot client against a temporary loopback verifier and a license-test fixture."""

import argparse
import json
import secrets
import subprocess
import sys
import tempfile
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from cryptography.fernet import Fernet
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import rsa

from backend.ledger import Ledger, digest
from backend.play import PACKAGE, Receipt, StoreError
from mock_http import handler


class FixturePlatform:
    def __init__(self):
        self.receipts = {}
        self.final = set()

    def lookup(self, token):
        if token not in self.receipts:
            raise StoreError("unknown_token", 422)
        return self.receipts[token]

    def finalize(self, token, product, consume):
        self.final.add(token)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as work:
        directory = Path(work)
        platform = FixturePlatform()
        key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
        ledger = Ledger(
            directory / "state.sqlite", Fernet.generate_key(), key, platform
        )
        device = digest("isolated Godot client")
        identity = ledger.session(device)
        ledger.confirm_backup(identity["owner"], identity["recovery"])
        initial = ledger.snapshot(identity["owner"], device)
        ledger.clock = lambda: __import__("time").time() - 4 * 86400
        expired = ledger.snapshot(identity["owner"], device)
        ledger.clock = __import__("time").time
        token = secrets.token_hex(30)
        platform.receipts[token] = Receipt(
            PACKAGE, "starter_pack", identity["owner"], "PURCHASED"
        )
        server = ThreadingHTTPServer(("127.0.0.1", 0), handler(ledger))
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        path = directory / "fixture.json"
        path.write_text(
            json.dumps(
                {
                    "origin": f"http://127.0.0.1:{server.server_port}",
                    "device": device,
                    "session": identity["session"],
                    "account": identity["owner"],
                    "reference": token,
                    "initial": initial,
                    "expired": expired,
                    "public": key.public_key()
                    .public_bytes(
                        serialization.Encoding.PEM,
                        serialization.PublicFormat.SubjectPublicKeyInfo,
                    )
                    .decode(),
                }
            ),
            encoding="utf8",
        )
        try:
            result = subprocess.run(
                [
                    args.godot,
                    "--headless",
                    "--path",
                    str(ROOT),
                    "--script",
                    "res://tests/store_flow.gd",
                    "--",
                    str(path),
                ],
                check=False,
                capture_output=True,
                text=True,
                encoding="utf8",
                timeout=45,
            )
            print(result.stdout)
            if result.stderr:
                print(result.stderr, file=sys.stderr)
            if (
                result.returncode
                or "STORE FLOW failed=0" not in result.stdout
                or "SCRIPT ERROR" in result.stderr
            ):
                return 1
            if token not in platform.final:
                return 1
        finally:
            server.shutdown()
            server.server_close()
            thread.join()
    return 0


if __name__ == "__main__":
    sys.exit(main())
