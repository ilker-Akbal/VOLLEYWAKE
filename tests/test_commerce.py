"""Ledger, platform contract and loopback HTTP tests. All receipts stay in temporary databases."""

import base64
import concurrent.futures
import json
import secrets
import tempfile
import threading
import unittest
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request, urlopen

from cryptography.exceptions import InvalidSignature
from cryptography.fernet import Fernet
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.asymmetric import padding, rsa

from backend.ledger import COSMETICS, PRODUCTS, Ledger, digest
from backend.play import PACKAGE, GooglePlay, Receipt, StoreError
from mock_http import ThreadingHTTPServer, handler


class TestPlay:
    def __init__(self):
        self.receipts = {}
        self.failing = False
        self.down = False
        self.voided = set()
        self.settled = set()

    def lookup(self, token):
        if self.down:
            raise StoreError("offline", 503)
        if token not in self.receipts:
            raise StoreError("unknown_token", 422)
        return self.receipts[token]

    def finalize(self, token, product, consume):
        if self.failing:
            raise StoreError("retry", 503)
        self.settled.add(token)

    def voids(self, start, end):
        return iter(self.voided)


class Commerce(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.key = rsa.generate_private_key(public_exponent=65537, key_size=2048)

    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.server = TestPlay()
        self.enc = Fernet.generate_key()
        self.path = Path(self.temp.name) / "commerce.sqlite"
        self.ledger = Ledger(self.path, self.enc, self.key, self.server)
        self.device = digest("test-installation")
        self.identity = self.ledger.session(self.device)
        self.owner = self.identity["owner"]
        self.ledger.confirm_backup(self.owner, self.identity["recovery"])

    def record(
        self, name="crystals_100", state="PURCHASED", owner=None, package=PACKAGE
    ):
        token = secrets.token_hex(32)
        self.server.receipts[token] = Receipt(
            package, name, owner if owner is not None else self.owner, state
        )
        return token

    def wallet(self):
        return json.loads(self.ledger.snapshot(self.owner, self.device)["payload"])

    def submit(self, product="crystals_100", **kwargs):
        token = self.record(product, **kwargs)
        return token, self.ledger.verify(self.owner, product, token)

    def test_catalog(self):
        self.assertEqual(
            [100, 550, 1200, 2500, 5500, 12000],
            [p["crystals"] for p in PRODUCTS.values() if p["kind"] == "consumable"],
        )
        self.assertEqual(
            {"remove_ads", "starter_pack"},
            {p for p, k in PRODUCTS.items() if k["kind"] == "permanent"},
        )
        self.assertNotIn("price", str(PRODUCTS))

    def test_duplicate_callback_after_consumption(self):
        token, _ = self.submit()
        self.server.down = True
        self.assertEqual(
            "Consumed", self.ledger.verify(self.owner, "crystals_100", token)
        )
        self.assertEqual(100, self.wallet()["paid"])

    def test_parallel_callback(self):
        token = self.record()
        with concurrent.futures.ThreadPoolExecutor(8) as pool:
            list(
                pool.map(
                    lambda _: self.ledger.verify(self.owner, "crystals_100", token),
                    range(12),
                )
            )
        self.assertEqual(100, self.wallet()["paid"])

    def test_pending_transitions(self):
        token, outcome = self.submit(state="PENDING")
        self.assertEqual("Pending", outcome)
        self.assertEqual(0, self.wallet()["paid"])
        self.server.receipts[token] = Receipt(
            PACKAGE, "crystals_100", self.owner, "PURCHASED"
        )
        self.assertEqual(
            "Consumed", self.ledger.verify(self.owner, "crystals_100", token)
        )

    def test_cancel(self):
        self.assertEqual("Cancelled", self.submit(state="CANCELLED")[1])
        self.assertEqual(0, self.wallet()["paid"])

    def test_network_during_checkout(self):
        token = self.record()
        self.server.down = True
        with self.assertRaises(StoreError):
            self.ledger.verify(self.owner, "crystals_100", token)
        self.assertEqual(0, self.wallet()["paid"])
        self.server.down = False
        self.assertEqual(
            "Consumed", self.ledger.verify(self.owner, "crystals_100", token)
        )

    def test_restart_and_lost_response(self):
        token = self.record()
        self.ledger = Ledger(self.path, self.enc, self.key, self.server)
        self.ledger.verify(self.owner, "crystals_100", token)
        self.ledger = Ledger(self.path, self.enc, self.key, self.server)
        self.assertEqual(
            "Consumed", self.ledger.verify(self.owner, "crystals_100", token)
        )
        self.assertEqual(100, self.wallet()["paid"])

    def test_finalize_outbox_after_restart(self):
        for sku, settled in [
            ("crystals_100", "Consumed"),
            ("remove_ads", "Acknowledged"),
        ]:
            with self.subTest(sku=sku):
                self.server.failing = True
                token, phase = self.submit(sku)
                self.assertEqual("Granted", phase)
                with self.ledger.transaction() as db:
                    ciphertext = db.execute(
                        "SELECT sealed FROM purchases WHERE token=?", (digest(token),)
                    ).fetchone()[0]
                    self.assertNotIn(token.encode(), bytes(ciphertext))
                self.server.failing = False
                self.ledger = Ledger(self.path, self.enc, self.key, self.server)
                self.ledger.reconcile()
                self.assertEqual(settled, self.ledger.verify(self.owner, sku, token))
                with self.ledger.transaction() as db:
                    self.assertIsNone(
                        db.execute(
                            "SELECT sealed FROM purchases WHERE token=?",
                            (digest(token),),
                        ).fetchone()[0]
                    )
        self.assertEqual(100, self.wallet()["paid"])

    def test_invalid_tokens(self):
        token = self.record()
        for product, invalid in [
            ("unknown", token),
            ("remove_ads", token),
            ("crystals_100", "made-up"),
            ("crystals_100", self.record(package="other.app")),
            ("crystals_100", self.record(owner="")),
        ]:
            with self.subTest(product=product), self.assertRaises(StoreError):
                self.ledger.verify(self.owner, product, invalid)
        self.assertEqual(0, self.wallet()["paid"])

    def test_other_player_cannot_bind_or_replay(self):
        token, _ = self.submit()
        other = self.ledger.session(digest("another"))["owner"]
        for t in [token, self.record()]:
            with self.assertRaises(StoreError):
                self.ledger.verify(other, "crystals_100", t)
        self.assertEqual(100, self.wallet()["paid"])

    def test_reinstall_restore_starter_and_entitlements(self):
        token, _ = self.submit("starter_pack")
        self.submit("remove_ads")
        device2 = digest("reinstall")
        session = self.ledger.session(device2, self.identity["recovery"])
        self.assertEqual(
            (self.owner, device2), self.ledger.authenticate(session["session"])
        )
        self.assertNotEqual(session["session"], self.identity["session"])
        self.ledger.verify(self.owner, "starter_pack", token)
        self.submit("starter_pack")
        wallet = json.loads(self.ledger.snapshot(self.owner, device2)["payload"])
        self.assertEqual(250, wallet["paid"])
        self.assertEqual(["remove_ads", "starter_pack"], wallet["entitlements"])
        self.assertEqual(["core_starter", "trail_starter"], wallet["items"])

    def test_wallet_stays_unready_until_backup_is_confirmed_or_recovered(self):
        self.identity = self.ledger.session(self.device)
        self.owner = self.identity["owner"]
        self.assertFalse(self.wallet()["recoverable"])
        with self.assertRaises(StoreError):
            self.ledger.confirm_backup(self.owner, secrets.token_urlsafe(32))
        self.ledger.confirm_backup(self.owner, self.identity["recovery"])
        self.assertTrue(self.wallet()["recoverable"])

    def test_recovery_never_falls_back_to_new_owner(self):
        with self.assertRaises(StoreError):
            self.ledger.session(self.device, secrets.token_urlsafe(32))
        with self.assertRaises(StoreError):
            self.ledger.authenticate(self.identity["recovery"])

    def test_refund_revoke_idempotent_and_no_offline_loss(self):
        token, _ = self.submit("remove_ads")
        self.server.down = True
        self.assertEqual(["remove_ads"], self.wallet()["entitlements"])
        self.server.voided.add(token)
        self.ledger.reconcile()
        self.ledger.reconcile()
        self.assertEqual("Revoked", self.ledger.verify(self.owner, "remove_ads", token))
        self.assertEqual([], self.wallet()["entitlements"])

    def test_starter_refund_removes_both_components(self):
        token, _ = self.submit("starter_pack")
        self.ledger.revoke(token)
        self.assertEqual([], self.wallet()["items"])
        self.assertEqual([], self.wallet()["entitlements"])
        self.assertEqual(0, self.wallet()["paid"])

    def test_void_before_verify(self):
        token = self.record()
        self.ledger.revoke(token)
        self.assertEqual(
            "Revoked", self.ledger.verify(self.owner, "crystals_100", token)
        )
        self.assertEqual(0, self.wallet()["paid"])

    def test_duplicate_spend_and_debt(self):
        token, _ = self.submit()
        item = min(
            (k for k, v in COSMETICS.items() if v["cost"] > 0 and not v["unlock"]),
            key=lambda k: COSMETICS[k]["cost"],
        )
        request = secrets.token_hex(16)
        with concurrent.futures.ThreadPoolExecutor(5) as pool:
            list(
                pool.map(
                    lambda _: self.ledger.spend(self.owner, item, request), range(9)
                )
            )
        cost = COSMETICS[item]["cost"]
        self.ledger.spend(self.owner, item, secrets.token_hex(16))
        self.assertEqual(100 - cost, self.wallet()["paid"])
        self.ledger.revoke(token)
        self.ledger.revoke(token)
        self.assertEqual(-cost, self.wallet()["paid"])
        with self.assertRaises(StoreError):
            self.ledger.spend(self.owner, "core_violet", secrets.token_hex(16))

    def test_replayed_spend_request_stays_bound_to_its_item(self):
        self.submit("crystals_550")
        a, b = [
            k for k, v in COSMETICS.items() if 0 < v["cost"] <= 150 and not v["unlock"]
        ][:2]
        self.ledger.spend(self.owner, a, secrets.token_hex(16))
        replay = secrets.token_hex(16)
        self.ledger.spend(self.owner, a, replay)
        with self.assertRaises(StoreError) as err:
            self.ledger.spend(self.owner, b, replay)
        self.assertEqual("idempotency_conflict", err.exception.state)

    def test_two_devices_cannot_overdraw(self):
        self.submit()
        items = [
            k
            for k, v in COSMETICS.items()
            if v["cost"] > 0 and not v["unlock"] and v["cost"] <= 100
        ]
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            jobs = [
                pool.submit(self.ledger.spend, self.owner, k, secrets.token_hex(16))
                for k in items
            ]
            for job in jobs:
                try:
                    job.result()
                except StoreError as e:
                    self.assertEqual("insufficient_paid_balance", e.state)
        wallet = self.wallet()
        self.assertGreaterEqual(wallet["paid"], 0)
        self.assertEqual(
            100, wallet["paid"] + sum(COSMETICS[k]["cost"] for k in wallet["items"])
        )

    def test_no_client_price_or_starter_spend(self):
        self.submit()
        with self.assertRaises(StoreError):
            self.ledger.spend(self.owner, "core_starter", secrets.token_hex(16))
        self.assertEqual(100, self.wallet()["paid"])

    def test_signed_wallet_and_erasure(self):
        blob = self.ledger.snapshot(self.owner, self.device)
        sig = base64.b64decode(blob["signature"])
        self.key.public_key().verify(
            sig, blob["payload"].encode(), padding.PKCS1v15(), hashes.SHA256()
        )
        with self.assertRaises(InvalidSignature):
            self.key.public_key().verify(
                sig, b'{"paid":12000}', padding.PKCS1v15(), hashes.SHA256()
            )
        self.ledger.erase_access(self.owner)
        with self.assertRaises(StoreError):
            self.ledger.authenticate(self.identity["session"])
        with self.assertRaises(StoreError):
            self.ledger.session(self.device, self.identity["recovery"])

    def test_real_http_routes(self):
        http = ThreadingHTTPServer(("127.0.0.1", 0), handler(self.ledger))
        thread = threading.Thread(target=http.serve_forever, daemon=True)
        thread.start()
        try:
            url = f"http://127.0.0.1:{http.server_port}/v1/"

            def post(route, payload, bearer=""):
                req = Request(
                    url + route,
                    data=json.dumps(payload).encode(),
                    headers={
                        "Content-Type": "application/json",
                        "Authorization": "Bearer " + bearer,
                    },
                )
                with urlopen(req, timeout=3) as response:
                    return json.load(response)

            with self.assertRaises(HTTPError):
                post("wallet", {})
            with self.assertRaises(HTTPError):
                post("recover", {"device": self.device})
            data = post(
                "recover",
                {"device": self.device, "recovery": self.identity["recovery"]},
            )
            token = self.record()
            self.assertEqual(
                "Consumed",
                post(
                    "verify",
                    {"product": "crystals_100", "token": token},
                    data["session"],
                )["state"],
            )
            self.assertEqual(
                100,
                json.loads(post("wallet", {}, data["session"])["wallet"]["payload"])[
                    "paid"
                ],
            )
        finally:
            http.shutdown()
            http.server_close()
            thread.join()

    def test_google_contract_url_fields_and_license_gate(self):
        google = GooglePlay.__new__(GooglePlay)
        google.package = PACKAGE
        response = {
            "testPurchaseContext": {},
            "purchaseStateContext": {"purchaseState": "PURCHASED"},
            "obfuscatedExternalAccountId": self.owner,
            "productLineItem": [
                {
                    "productId": "crystals_100",
                    "productOfferDetails": {
                        "quantity": 1,
                        "consumptionState": "CONSUMPTION_STATE_CONSUMED",
                    },
                }
            ],
        }
        calls = []

        def call(method, path, **kwargs):
            calls.append((method, path))
            return response

        google.request = call
        self.assertTrue(google.lookup("A/B").finalized)
        self.assertIn("A%2FB", calls[-1][1])
        google.finalize("A/B", "crystals_100", True)
        self.assertTrue(all(m == "GET" for m, _ in calls))
        response["productLineItem"][0]["productOfferDetails"]["consumptionState"] = (
            "CONSUMPTION_STATE_YET_TO_BE_CONSUMED"
        )
        google.finalize("A/B", "crystals_100", True)
        self.assertEqual("POST", calls[-1][0])
        self.assertTrue(calls[-1][1].endswith(":consume"))
        del response["testPurchaseContext"]
        with self.assertRaises(StoreError):
            google.lookup("A/B")
