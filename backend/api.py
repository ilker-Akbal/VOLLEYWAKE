"""Small ASGI JSON API. Uvicorn owns the socket, Caddy terminates TLS."""

import asyncio
import json
import logging
import re
import secrets
import threading
import time
from collections import Counter
from concurrent.futures import ThreadPoolExecutor

from . import schema, security
from .ledger import digest
from .play import StoreError

MAX_BODY = 12288
FIELDS = {
    "create": ("device", "public"),
    "recover": ("device", "public", "recovery"),
    "wallet": (),
    "confirm-backup": ("recovery",),
    "checkout": ("product", "currency", "micros"),
    "verify": ("product", "token"),
    "spend": ("item", "request", "expected_cost"),
    "rotate-recovery": ("recovery", "replacement"),
    "logout": (),
    "delete-access": ("confirm",),
}
LENGTHS = {
    "device": 64,
    "public": 160,
    "recovery": 100,
    "replacement": 86,
    "product": 64,
    "token": 4096,
    "item": 64,
    "request": 32,
    "confirm": 64,
}
PER_MINUTE = {
    "create": 4,
    "recover": 6,
    "rotate-recovery": 3,
    "delete-access": 3,
    "verify": 30,
    "checkout": 20,
    "spend": 30,
    "wallet": 90,
    "confirm-backup": 12,
    "logout": 10,
}
LOG = logging.getLogger("commerce")


def event(name, **fields):
    LOG.info(json.dumps(dict(event=name, **fields), separators=(",", ":")))


def unique_keys(pairs):
    result = dict(pairs)
    if len(result) != len(pairs):
        raise ValueError("duplicate fields")
    return result


def decode(route, raw):
    try:
        data = json.loads(raw.decode("utf8"), object_pairs_hook=unique_keys)
        if type(data) is not dict or set(data) != set(FIELDS[route]):
            raise ValueError
        for key, value in data.items():
            if key == "micros":
                if type(value) is not int or not 0 < value <= 10**15:
                    raise ValueError
            elif key == "currency":
                if type(value) is not str or not re.fullmatch(r"[A-Z]{3}", value):
                    raise ValueError
            elif key == "expected_cost":
                if type(value) is not int or not 0 < value <= 1_000_000:
                    raise ValueError
            elif type(value) is not str or not 1 <= len(value) <= LENGTHS[key]:
                raise ValueError
    except (ValueError, RecursionError, UnicodeError):
        raise StoreError("invalid_request", 422) from None
    return data


class Limits:
    def __init__(self):
        self.minute = -1
        self.counts = Counter()
        self.lock = threading.Lock()
        self.salt = secrets.token_hex(16)

    def check(self, route, identity, factor=1):
        key = (route, digest(self.salt + identity))
        with self.lock:
            minute = int(time.monotonic() // 60)
            if self.minute != minute:
                self.counts.clear()
                self.minute = minute
            if key not in self.counts and len(self.counts) >= 8192:
                raise StoreError("capacity", 503)
            if self.counts[key] >= PER_MINUTE[route] * factor:
                raise StoreError("rate_limited", 429)
            self.counts[key] += 1


def dispatch(ledger, limits, route, raw, headers):
    body = decode(route, raw)
    if route in {"create", "recover"}:
        key = security.device_key(body["public"], body["device"])
        nonce = security.verify_proof(
            key, ledger.realm, route, "", raw, headers, ledger.now()
        )
        ledger.remember_proof(body["device"], nonce)
        return ledger.session(body["device"], body.get("recovery"), body["public"])
    auth = headers.get("authorization", "")
    if not re.fullmatch(r"Bearer [A-Za-z0-9_-]{43}", auth):
        raise StoreError("unauthorized", 401)
    bearer = auth[7:]
    owner, device = ledger.authenticate(bearer, route=route, raw=raw, headers=headers)
    limits.check(route, "owner/" + owner)
    context = security.active_session.set(digest(bearer))
    try:
        state = "Ready"
        if route == "confirm-backup":
            ledger.confirm_backup(owner, body["recovery"])
        elif route == "checkout":
            state = ledger.checkout(owner, body["product"])
        elif route == "verify":
            state = ledger.verify(owner, body["product"], body["token"])
        elif route == "spend":
            state = ledger.spend(
                owner, body["item"], body["request"], body["expected_cost"]
            )
        elif route == "delete-access":
            if body["confirm"] != owner:
                raise StoreError("confirmation_required", 409)
            ledger.erase_access(owner)
            return {"state": "Deleted"}
        elif route == "rotate-recovery":
            ledger.rotate(owner, body["recovery"], body["replacement"])
            return {"state": "Rotated"}
        elif route == "logout":
            ledger.logout(bearer)
            return {"state": "LoggedOut"}
        return {"state": state, "wallet": ledger.snapshot(owner, device)}
    finally:
        security.active_session.reset(context)


def readiness(ledger):
    with ledger.transaction(write=False) as db:
        current = db.execute("PRAGMA user_version").fetchone()[0] == schema.VERSION
        last = db.execute(
            "SELECT milliseconds FROM cursors WHERE name='voids'"
        ).fetchone()
        oldest = db.execute(
            "SELECT min(created) FROM purchases WHERE state='Granted'"
        ).fetchone()[0]
        if (
            not current
            or not last
            or not ledger.fresh(db)
            or (oldest and ledger.now() - oldest > 3600)
        ):
            raise StoreError("reconciliation_required", 503)
    return {"state": "ready", "realm": ledger.realm, "live_payments": False}


class Application:
    def __init__(self, ledger):
        self.ledger = ledger
        self.limits = Limits()
        self.pool = ThreadPoolExecutor(max_workers=6, thread_name_prefix="commerce")
        self.slots = threading.BoundedSemaphore(6)

    async def work(self, fn, *args):
        if not self.slots.acquire(blocking=False):
            raise StoreError("capacity", 503)
        task = asyncio.get_running_loop().run_in_executor(self.pool, fn, *args)
        task.add_done_callback(lambda _: self.slots.release())
        return await asyncio.wait_for(asyncio.shield(task), timeout=24)

    async def body(self, receive):
        total = bytearray()
        while True:
            msg = await receive()
            if msg["type"] != "http.request":
                raise StoreError("disconnected", 400)
            if len(total) + len(msg["body"]) > MAX_BODY:
                raise StoreError("too_large", 413)
            total.extend(msg["body"])
            if not msg.get("more_body"):
                return bytes(total)

    async def __call__(self, scope, receive, send):
        route, status = "unknown", 200
        start = time.monotonic()
        try:
            path = scope["path"]
            if scope.get("query_string"):
                raise StoreError("unknown_route", 404)
            if path in ("/healthz", "/readyz") and scope["method"] == "GET":
                route = path[1:]
                data = (
                    {"state": "alive"}
                    if route == "healthz"
                    else await self.work(readiness, self.ledger)
                )
            else:
                if not path.startswith("/v1/") or path[4:] not in FIELDS:
                    raise StoreError("unknown_route", 404)
                route = path[4:]
                if scope["method"] != "POST":
                    raise StoreError("method_not_allowed", 405)
                headers = {}
                for key, value in scope["headers"]:
                    name = key.decode("latin1").lower()
                    if name in headers or len(value) > 2048:
                        raise StoreError("invalid_headers")
                    headers[name] = value.decode("latin1")
                if (
                    headers.get("content-type", "").split(";")[0].strip().lower()
                    != "application/json"
                ):
                    raise StoreError("json_required", 415)
                length = headers.get("content-length")
                if length is not None and (
                    not re.fullmatch(r"[0-9]{1,6}", length) or int(length) > MAX_BODY
                ):
                    raise StoreError("too_large", 413)
                self.limits.check(route, "ip/" + (scope.get("client") or ("local",))[0])
                raw = await asyncio.wait_for(self.body(receive), timeout=5)
                data = await self.work(
                    dispatch, self.ledger, self.limits, route, raw, headers
                )
        except StoreError as exc:
            status, data = exc.status, {"error": exc.state}
        except TimeoutError:
            status, data = 408, {"error": "timeout"}
        except Exception:  # noqa: BLE001 - never send provider/SQLite details over HTTP.
            status, data = 503, {"error": "temporarily_unavailable"}
        payload = json.dumps(data, separators=(",", ":")).encode()
        headers_out = [
            (b"content-type", b"application/json"),
            (b"cache-control", b"no-store"),
            (b"content-length", str(len(payload)).encode()),
        ]
        if status == 429:
            headers_out.append((b"retry-after", b"60"))
        await send(
            {"type": "http.response.start", "status": status, "headers": headers_out}
        )
        await send({"type": "http.response.body", "body": payload})
        event(
            "request",
            route=route,
            status=status,
            ms=round((time.monotonic() - start) * 1000),
        )
