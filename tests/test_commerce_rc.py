"""Regression tests for the release candidate. All receipts and device identities are synthetic."""

import asyncio
import base64
import hashlib
import json
import secrets
import sqlite3
import tempfile
import threading
import unittest
from concurrent.futures import ThreadPoolExecutor
from contextlib import closing
from pathlib import Path
from unittest.mock import patch

from cryptography.fernet import Fernet, InvalidToken
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec, rsa
from test_commerce import TestPlay

from backend import backup, schema, security
from backend.api import MAX_BODY, Application, Limits, decode, dispatch, readiness
from backend.catalog import COSMETICS
from backend.ledger import SCHEMA, Ledger, digest
from backend.play import PACKAGE, GooglePlay, Receipt, StoreError
from backend.server import initialize, load


class Device:
    def __init__(self):
        self.key = ec.generate_private_key(ec.SECP256R1())
        der = self.key.public_key().public_bytes(
            serialization.Encoding.DER, serialization.PublicFormat.SubjectPublicKeyInfo
        )
        self.public = base64.b64encode(der).decode()
        self.device = hashlib.sha256(der).hexdigest()

    def sign(self, realm, route, bearer, raw, stamp):
        nonce = secrets.token_hex(16)
        message = "\n".join(
            (
                "VOLLEYWAKE/1",
                realm,
                route,
                digest(bearer),
                hashlib.sha256(raw).hexdigest(),
                str(stamp),
                nonce,
            )
        )
        sig = self.key.sign(message.encode(), ec.ECDSA(hashes.SHA256()))
        return {
            "x-store-proof": base64.b64encode(sig).decode(),
            "x-store-time": str(stamp),
            "x-store-nonce": nonce,
            "authorization": "Bearer " + bearer,
        }


class HardenedCommerce(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.signing = rsa.generate_private_key(public_exponent=65537, key_size=2048)

    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.platform = TestPlay()
        self.enc = Fernet.generate_key()
        self.now = 1827200000
        self.ledger = Ledger(
            self.root / "test.sqlite",
            self.enc,
            self.signing,
            self.platform,
            clock=lambda: self.now,
        )
        self.limits = Limits()
        self.device = Device()
        self.identity = self.call(
            "create",
            {"device": self.device.device, "public": self.device.public},
            bearer="",
        )
        self.owner = self.identity["owner"]

    def call(self, route, body, *, device=None, bearer=None):
        token = self.identity["session"] if bearer is None else bearer
        raw = json.dumps(body).encode()
        signer = device or self.device
        headers = signer.sign("mock", route, token, raw, self.now)
        return dispatch(self.ledger, self.limits, route, raw, headers)

    def confirm(self):
        self.call("confirm-backup", {"recovery": self.identity["recovery"]})

    def receipt(self, product="crystals_100", realm="mock"):
        token = secrets.token_hex(32)
        self.platform.receipts[token] = Receipt(
            PACKAGE, product, self.owner, "PURCHASED", realm=realm
        )
        return token

    def raises_state(self, expected, function, *args, **kwargs):
        with self.assertRaises(StoreError) as caught:
            function(*args, **kwargs)
        self.assertEqual(expected, caught.exception.state)

    def test_server_requires_backup_for_launch_and_grant(self):
        token = self.receipt()
        self.raises_state(
            "backup_confirmation_required",
            self.call,
            "checkout",
            {"product": "crystals_100", "currency": "USD", "micros": 990000},
        )
        self.raises_state(
            "backup_confirmation_required",
            self.call,
            "verify",
            {"product": "crystals_100", "token": token},
        )
        self.confirm()
        self.raises_state(
            "invalid_request",
            self.call,
            "checkout",
            {"product": "crystals_100", "currency": "USD", "micros": 0},
        )
        self.assertEqual(
            "Authorized",
            self.call(
                "checkout",
                {"product": "crystals_100", "currency": "USD", "micros": 990000},
            )["state"],
        )
        self.raises_state(
            "invalid_product",
            self.call,
            "checkout",
            {"product": "unknown", "currency": "USD", "micros": 990000},
        )

    def test_key_binding_nonce_session_lifetime_and_logout(self):
        raw = b"{}"
        token = self.identity["session"]
        self.raises_state(
            "device_proof_required", self.call, "wallet", {}, device=Device()
        )
        headers = self.device.sign("mock", "wallet", token, raw, self.now)
        dispatch(self.ledger, self.limits, "wallet", raw, headers)
        self.raises_state(
            "device_proof_reused",
            dispatch,
            self.ledger,
            self.limits,
            "wallet",
            raw,
            headers,
        )
        self.now += security.SESSION_SECONDS
        self.raises_state("unauthorized", self.call, "wallet", {})
        replacement = self.call(
            "recover",
            {
                "device": self.device.device,
                "public": self.device.public,
                "recovery": self.identity["recovery"],
            },
            bearer="",
        )["session"]
        self.call("logout", {}, bearer=replacement)
        self.raises_state("unauthorized", self.call, "wallet", {}, bearer=replacement)

    def test_recovery_rotation_device_transfer(self):
        new = secrets.token_hex(32)
        self.call(
            "rotate-recovery",
            {"recovery": self.identity["recovery"], "replacement": new},
        )
        self.raises_state("unauthorized", self.call, "wallet", {})
        other = Device()
        body = {
            "device": other.device,
            "public": other.public,
            "recovery": self.identity["recovery"],
        }
        self.raises_state(
            "invalid_recovery", self.call, "recover", body, device=other, bearer=""
        )
        body["recovery"] = new
        transfer = self.call("recover", body, device=other, bearer="")
        self.assertEqual(self.owner, transfer["owner"])
        wallet = self.call("wallet", {}, device=other, bearer=transfer["session"])
        self.assertEqual(
            other.device, json.loads(wallet["wallet"]["payload"])["device"]
        )

    def test_verify_overlap_with_deletion_and_revocation(self):
        self.confirm()
        token = self.receipt()
        entered, resume = threading.Event(), threading.Event()
        original = self.platform.lookup

        def wait_for_change(t):
            entered.set()
            self.assertTrue(resume.wait(5))
            return original(t)

        with (
            patch.object(self.platform, "lookup", wait_for_change),
            ThreadPoolExecutor(1) as pool,
        ):
            job = pool.submit(
                self.call, "verify", {"product": "crystals_100", "token": token}
            )
            self.assertTrue(entered.wait(5))
            self.call("delete-access", {"confirm": self.owner})
            resume.set()
            self.raises_state("unauthorized", job.result)
        with self.ledger.transaction(False) as db:
            self.assertEqual(
                0, db.execute("SELECT count(*) FROM purchases").fetchone()[0]
            )

    def test_pending_outbox_blocks_erasure_and_serializes_finalize(self):
        self.confirm()
        token = self.receipt()
        started, resume = threading.Event(), threading.Event()
        with (
            patch.object(self.platform, "finalize") as finish,
            ThreadPoolExecutor(2) as pool,
        ):

            def delayed(*_args):
                started.set()
                self.assertTrue(resume.wait(5))

            finish.side_effect = delayed
            job = pool.submit(self.ledger.verify, self.owner, "crystals_100", token)
            self.assertTrue(started.wait(5))
            self.raises_state(
                "settlement_pending", self.ledger.erase_access, self.owner
            )
            self.assertEqual(
                "Granted", self.ledger.verify(self.owner, "crystals_100", token)
            )
            resume.set()
            self.assertEqual("Consumed", job.result())
            self.assertEqual(1, finish.call_count)

    def test_two_accounts_race_same_receipt(self):
        self.confirm()
        second = self.ledger.session(digest("second"))
        self.ledger.confirm_backup(second["owner"], second["recovery"])
        token = self.receipt()
        with ThreadPoolExecutor(2) as pool:
            jobs = [
                pool.submit(self.ledger.verify, owner, "crystals_100", token)
                for owner in (self.owner, second["owner"])
            ]
            self.assertEqual("Consumed", jobs[0].result())
            self.raises_state("ownership_mismatch", jobs[1].result)
        with self.ledger.transaction(False) as db:
            self.assertEqual(
                100, db.execute("SELECT sum(balance) FROM owners").fetchone()[0]
            )

    def test_finalized_platform_response_lost_both_kinds(self):
        self.confirm()
        for sku, phase in (
            ("crystals_100", "Consumed"),
            ("remove_ads", "Acknowledged"),
        ):
            t = self.receipt(sku)
            completed = set()

            def finalize(token, *_args, completed=completed):
                if token not in completed:
                    completed.add(token)
                    raise StoreError("platform_unavailable", 503)

            with patch.object(self.platform, "finalize", finalize):
                self.assertEqual("Granted", self.ledger.verify(self.owner, sku, t))
                self.ledger.reconcile()
                self.assertEqual(phase, self.ledger.verify(self.owner, sku, t))
        self.assertEqual(
            100, json.loads(self.call("wallet", {})["wallet"]["payload"])["paid"]
        )

    def test_worker_lag_blocks_spend_and_checkout_and_price_must_match(self):
        self.confirm()
        token = self.receipt()
        self.ledger.verify(self.owner, "crystals_100", token)
        item = min(
            (k for k, v in COSMETICS.items() if v["cost"] and not v["unlock"]),
            key=lambda k: COSMETICS[k]["cost"],
        )
        cost = COSMETICS[item]["cost"]
        self.raises_state(
            "price_changed",
            self.ledger.spend,
            self.owner,
            item,
            secrets.token_hex(16),
            cost + 1,
        )
        self.ledger.reconcile()
        self.now += security.WORKER_SECONDS + 1
        self.raises_state(
            "reconciliation_required", self.ledger.checkout, self.owner, "crystals_100"
        )
        self.raises_state(
            "reconciliation_required",
            self.ledger.spend,
            self.owner,
            item,
            secrets.token_hex(16),
            cost,
        )
        self.platform.voided.add(token)
        self.ledger.reconcile()
        self.raises_state(
            "insufficient_paid_balance",
            self.ledger.spend,
            self.owner,
            item,
            secrets.token_hex(16),
            cost,
        )
        self.now += 29 * 86400
        self.raises_state(
            "void_history_gap_needs_operator_reconciliation", self.ledger.reconcile
        )
        self.raises_state("reconciliation_required", readiness, self.ledger)

    def test_realm_keys_db_and_receipt_partition(self):
        self.confirm()
        self.raises_state(
            "receipt_realm_mismatch",
            self.ledger.verify,
            self.owner,
            "crystals_100",
            self.receipt(realm="license"),
        )
        with self.assertRaises(ValueError):
            Ledger(
                self.ledger.database, Fernet.generate_key(), self.signing, self.platform
            )
        self.platform.realm = "production"
        with self.assertRaises(ValueError):
            Ledger(
                self.ledger.database,
                self.enc,
                self.signing,
                self.platform,
                realm="production",
            )
        prod = Ledger(
            self.root / "prod.sqlite",
            Fernet.generate_key(),
            self.signing,
            self.platform,
            realm="production",
        )
        account = prod.session(self.device.device, public=self.device.public)
        prod.confirm_backup(account["owner"], account["recovery"])
        self.raises_state(
            "production_checkout_disabled",
            prod.checkout,
            account["owner"],
            "crystals_100",
        )
        self.raises_state(
            "production_checkout_disabled",
            prod.verify,
            account["owner"],
            "crystals_100",
            self.receipt(realm="production"),
        )

    def test_play_v2_receipt_classes_and_partial_refund(self):
        play = GooglePlay.__new__(GooglePlay)
        play.package = PACKAGE
        data = {
            "purchaseStateContext": {"purchaseState": "PURCHASED"},
            "obfuscatedExternalAccountId": self.owner,
            "productLineItem": [
                {
                    "productId": "remove_ads",
                    "productOfferDetails": {"quantity": 1, "refundableQuantity": 1},
                }
            ],
        }
        play.request = lambda *_: data
        for realm, test, allowed in (
            ("production", False, True),
            ("license", False, False),
            ("license", True, True),
            ("production", True, False),
        ):
            play.realm = realm
            if test:
                data["testPurchaseContext"] = {}
            else:
                data.pop("testPurchaseContext", None)
            if allowed:
                self.assertEqual(realm, play.lookup("fixture").realm)
            else:
                self.raises_state("receipt_realm_mismatch", play.lookup, "fixture")
        play.realm = "license"
        data["productLineItem"][0]["productOfferDetails"]["refundableQuantity"] = 0
        self.raises_state("refunded_quantity", play.lookup, "fixture")

    def test_api_shapes_limits_logs_and_probes(self):
        app = Application(self.ledger)
        self.addCleanup(app.pool.shutdown)

        async def request(path, method="GET", raw=b"", extra=()):
            result = []

            async def recv():
                return {"type": "http.request", "body": raw, "more_body": False}

            async def send(m):
                result.append(m)

            await app(
                {
                    "type": "http",
                    "method": method,
                    "path": path,
                    "headers": [(b"content-type", b"application/json"), *extra],
                    "client": ("fixture", 123),
                },
                recv,
                send,
            )
            return result[0]["status"]

        with self.assertLogs("commerce", level="INFO") as log:
            self.assertEqual(200, asyncio.run(request("/healthz")))
            self.assertEqual(503, asyncio.run(request("/readyz")))
            self.ledger.reconcile()
            self.assertEqual(200, asyncio.run(request("/readyz")))
            self.assertEqual(
                413, asyncio.run(request("/v1/verify", "POST", b"x" * (MAX_BODY + 1)))
            )
            self.assertEqual(
                422, asyncio.run(request("/v1/spend", "POST", b'{"private_marker":1}'))
            )
        self.assertNotIn("private_marker", "".join(log.output))
        for _ in range(4):
            app.limits.check("create", "one")
        self.raises_state("rate_limited", app.limits.check, "create", "one")
        self.raises_state("invalid_request", decode, "wallet", b'{"x":0,"x":1}')
        for _ in range(6):
            app.slots.acquire()
        self.assertEqual(503, asyncio.run(request("/readyz")))

    def test_legacy_migration_requires_explicit_adoption(self):
        path = self.root / "legacy.sqlite"
        with closing(sqlite3.connect(path)) as db:
            db.executescript(SCHEMA)
            db.execute(
                "INSERT INTO owners(id,recovery,balance) VALUES(?,?,?)",
                (self.owner, digest("old"), 48),
            )
            db.execute(
                "INSERT INTO sessions VALUES(?,?,?)",
                (digest("old session"), self.owner, self.device.device),
            )
            db.commit()
        with self.assertRaises(ValueError):
            Ledger(path, self.enc, self.signing, self.platform)
        imported = Ledger(
            path, self.enc, self.signing, self.platform, adopt_legacy=True
        )
        with imported.transaction(False) as db:
            self.assertEqual(
                schema.VERSION, db.execute("PRAGMA user_version").fetchone()[0]
            )
            self.assertEqual(48, db.execute("SELECT balance FROM owners").fetchone()[0])
            self.assertEqual(
                0, db.execute("SELECT count(*) FROM sessions").fetchone()[0]
            )

    def test_encrypted_restore_key_db_outbox_and_review_hold(self):
        keys, data = self.root / "keys", self.root / "data"
        initialize(keys)
        source = load(data, keys, "mock", create=True)
        source.platform = self.platform
        ident = source.session(self.device.device)
        source.confirm_backup(ident["owner"], ident["recovery"])
        token = secrets.token_hex(32)
        self.platform.receipts[token] = Receipt(
            PACKAGE, "crystals_100", ident["owner"], "PURCHASED"
        )
        self.platform.failing = True
        self.assertEqual(
            "Granted", source.verify(ident["owner"], "crystals_100", token)
        )
        key, wrong, archive = (
            self.root / "wrap",
            self.root / "wrong",
            self.root / "snapshot.enc",
        )
        backup.write_new(key, Fernet.generate_key())
        backup.write_new(wrong, Fernet.generate_key())
        backup.backup(data, keys, "mock", key, archive)
        self.assertNotIn(token.encode(), archive.read_bytes())
        target = self.root / "restore"
        with self.assertRaises(InvalidToken):
            backup.restore(archive, wrong, target, "mock")
        with self.assertRaises(ValueError):
            backup.restore(archive, key, target, "license")
        self.assertFalse(target.exists())
        backup.restore(archive, key, target, "mock")
        with self.assertRaises(ValueError):
            backup.restore(archive, key, target, "mock")
        kd, dd = target / "keys/mock", target / "data/mock"
        restored = load(dd, kd, "mock")
        self.raises_state("unauthorized", restored.authenticate, ident["session"])
        self.raises_state(
            "restore_review_required",
            restored.session,
            self.device.device,
            ident["recovery"],
        )
        self.platform.failing = False
        restored.platform = self.platform
        restored.reconcile()
        review = self.root / "review"
        review.write_text(
            "Mock ledger, pending settlement, balances and identity verified."
        )
        backup.release(dd, kd, "mock", review)
        restored.session(self.device.device, ident["recovery"])
        self.assertEqual(
            "Consumed", restored.verify(ident["owner"], "crystals_100", token)
        )
        self.assertEqual(
            100,
            json.loads(
                restored.snapshot(ident["owner"], self.device.device)["payload"]
            )["paid"],
        )
        self.assertEqual(
            (keys / "verifier-public.pem").read_bytes(),
            (kd / "verifier-public.pem").read_bytes(),
        )
