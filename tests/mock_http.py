"""Loopback-only compatibility fixture for the previous Godot integration suite."""

import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from backend.play import StoreError


def handler(ledger):
    if ledger.realm != "mock":
        raise ValueError("fixture requires mock ledger")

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
