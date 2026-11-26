"""An authenticated commercial wallet. One SQLite transaction owns each money mutation."""

import base64
import hashlib
import hmac
import json
import re
import secrets
import sqlite3
import time
from contextlib import contextmanager

from cryptography.fernet import Fernet
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.asymmetric import padding

from . import schema, security
from .catalog import COSMETICS, PRODUCTS
from .play import PACKAGE, StoreError

ID64 = re.compile(r"[0-9a-f]{64}\Z")
SCHEMA = """
PRAGMA journal_mode=WAL;
CREATE TABLE IF NOT EXISTS owners (
 id TEXT PRIMARY KEY, recovery TEXT UNIQUE, balance INTEGER NOT NULL DEFAULT 0,
 revision INTEGER NOT NULL DEFAULT 0, backed_up INTEGER NOT NULL DEFAULT 0, deleted INTEGER NOT NULL DEFAULT 0);
CREATE TABLE IF NOT EXISTS sessions (
 secret TEXT PRIMARY KEY, owner TEXT NOT NULL REFERENCES owners(id), device TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS purchases (
 token TEXT PRIMARY KEY, owner TEXT NOT NULL REFERENCES owners(id), product TEXT NOT NULL,
 credit INTEGER NOT NULL, state TEXT NOT NULL, sealed BLOB, created INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS spends (
 owner TEXT NOT NULL REFERENCES owners(id), request TEXT NOT NULL, item TEXT NOT NULL, cost INTEGER NOT NULL,
 PRIMARY KEY(owner,request), UNIQUE(owner,item));
CREATE TABLE IF NOT EXISTS spend_requests (
 owner TEXT NOT NULL REFERENCES owners(id), request TEXT NOT NULL, item TEXT NOT NULL,
 PRIMARY KEY(owner,request));
INSERT OR IGNORE INTO spend_requests(owner,request,item) SELECT owner,request,item FROM spends;
CREATE TABLE IF NOT EXISTS voids (token TEXT PRIMARY KEY);
CREATE TABLE IF NOT EXISTS cursors (name TEXT PRIMARY KEY, milliseconds INTEGER NOT NULL);
"""


def digest(value):
    return hashlib.sha256(value.encode()).hexdigest()


class Ledger:
    def __init__(
        self,
        database,
        encryption_key,
        signing_key,
        platform,
        package=PACKAGE,
        *,
        realm="mock",
        adopt_legacy=False,
        clock=time.time,
    ):
        self.database = str(database)
        self.seal = Fernet(encryption_key)
        self.signing = signing_key
        self.platform = platform
        self.package = package
        self.realm, self.clock = realm, clock
        if (
            realm not in {"mock", "license", "production"}
            or getattr(platform, "realm", "mock") != realm
        ):
            raise ValueError("platform realm mismatch")
        schema.migrate(self, SCHEMA, encryption_key, adopt_legacy)

    def now(self):
        return int(self.clock())

    @contextmanager
    def transaction(self, write=True):
        db = sqlite3.connect(self.database, timeout=4, isolation_level=None)
        db.row_factory = sqlite3.Row
        try:
            db.execute("PRAGMA foreign_keys=ON")
            db.execute("BEGIN IMMEDIATE" if write else "BEGIN")
            yield db
            db.commit()
        except BaseException:
            db.rollback()
            raise
        finally:
            db.close()

    def session(self, device, recovery=None, public=""):
        if not isinstance(device, str) or not ID64.fullmatch(device):
            raise StoreError("invalid_device")
        if public or self.realm != "mock":
            security.device_key(public, device)
        token = secrets.token_urlsafe(32)
        with self.transaction() as db:
            if db.execute("SELECT 1 FROM meta WHERE name='restore_hold'").fetchone():
                raise StoreError("restore_review_required", 503)
            if recovery is None:
                owner = secrets.token_hex(32)
                recovery = secrets.token_urlsafe(32)
                db.execute(
                    "INSERT INTO owners(id,recovery) VALUES(?,?)",
                    (owner, digest(recovery)),
                )
                response = {"recovery": recovery}
            else:
                if not isinstance(recovery, str) or not 40 <= len(recovery) <= 100:
                    raise StoreError("invalid_recovery", 403)
                row = db.execute(
                    "SELECT id FROM owners WHERE recovery=? AND deleted=0",
                    (digest(recovery),),
                ).fetchone()
                if not row:
                    raise StoreError("invalid_recovery", 403)
                owner = row["id"]
                db.execute(
                    "UPDATE owners SET backed_up=1,revision=revision+1 WHERE id=? AND backed_up=0",
                    (owner,),
                )
                db.execute("DELETE FROM sessions WHERE owner=?", (owner,))
                response = {}
            db.execute(
                "INSERT INTO sessions(secret,owner,device,expires,public) VALUES(?,?,?,?,?)",
                (
                    digest(token),
                    owner,
                    device,
                    self.now() + security.SESSION_SECONDS,
                    public,
                ),
            )
        return dict(response, session=token, owner=owner)

    def confirm_backup(self, owner, recovery):
        if not isinstance(recovery, str) or not 40 <= len(recovery) <= 100:
            raise StoreError("invalid_recovery", 403)
        with self.transaction() as db:
            self.guard(db, owner)
            row = db.execute(
                "SELECT recovery FROM owners WHERE id=? AND deleted=0", (owner,)
            ).fetchone()
            if not row or not hmac.compare_digest(row[0], digest(recovery)):
                raise StoreError("invalid_recovery", 403)
            db.execute(
                "UPDATE owners SET backed_up=1,revision=revision+1 WHERE id=? AND backed_up=0",
                (owner,),
            )

    def authenticate(self, bearer, *, route="", raw=b"", headers=None):
        with self.transaction(write=False) as db:
            row = db.execute(
                "SELECT * FROM sessions WHERE secret=? AND expires>?",
                (digest(bearer), self.now()),
            ).fetchone()
            if not row:
                raise StoreError("unauthorized", 401)
        if row["public"] or self.realm != "mock":
            key = security.device_key(row["public"], row["device"])
            nonce = security.verify_proof(
                key, self.realm, route, bearer, raw, headers or {}, self.now()
            )
            self.remember_proof(row["device"], nonce)
        return row["owner"], row["device"]

    def remember_proof(self, device, nonce):
        with self.transaction() as db:
            db.execute("DELETE FROM proofs WHERE expires<?", (self.now(),))
            if not db.execute(
                "INSERT OR IGNORE INTO proofs VALUES(?,?,?)",
                (device, nonce, self.now() + 185),
            ).rowcount:
                raise StoreError("device_proof_reused", 401)

    def guard(self, db, owner, commercial=False):
        if db.execute("SELECT 1 FROM meta WHERE name='restore_hold'").fetchone():
            raise StoreError("restore_review_required", 503)
        current = security.active_session.get()
        if (
            current
            and not db.execute(
                "SELECT 1 FROM sessions WHERE secret=? AND owner=? AND expires>?",
                (current, owner, self.now()),
            ).fetchone()
        ):
            raise StoreError("unauthorized", 401)
        row = db.execute(
            "SELECT backed_up FROM owners WHERE id=? AND deleted=0", (owner,)
        ).fetchone()
        if not row:
            raise StoreError("unauthorized", 401)
        if commercial:
            if self.realm == "production":
                raise StoreError("production_checkout_disabled", 403)
            if not row[0]:
                raise StoreError("backup_confirmation_required", 409)
            if not self.fresh(db):
                raise StoreError("reconciliation_required", 503)

    def fresh(self, db):
        if db.execute("SELECT 1 FROM meta WHERE name='restore_hold'").fetchone():
            return False
        last = db.execute(
            "SELECT milliseconds FROM cursors WHERE name='voids'"
        ).fetchone()
        if not last:
            return self.realm == "mock"
        return 0 <= self.now() - last[0] // 1000 <= security.WORKER_SECONDS

    def checkout(self, owner, product):
        if product not in PRODUCTS:
            raise StoreError("invalid_product", 422)
        with self.transaction(write=False) as db:
            self.guard(db, owner, True)
            if (
                PRODUCTS[product]["kind"] == "permanent"
                and db.execute(
                    "SELECT 1 FROM purchases WHERE owner=? AND product=? AND state!='Revoked'",
                    (owner, product),
                ).fetchone()
            ):
                raise StoreError("already_owned", 409)
        return "Authorized"

    def rotate(self, owner, old, new):
        if (
            not isinstance(new, str)
            or not re.fullmatch(r"[A-Za-z0-9_-]{43,86}", new)
            or new == old
        ):
            raise StoreError("invalid_replacement")
        with self.transaction() as db:
            self.guard(db, owner)
            if not db.execute(
                "UPDATE owners SET recovery=?,backed_up=0,revision=revision+1 WHERE id=? AND recovery=?",
                (digest(new), owner, digest(old)),
            ).rowcount:
                raise StoreError("invalid_recovery", 403)
            db.execute("DELETE FROM sessions WHERE owner=?", (owner,))

    def logout(self, bearer):
        with self.transaction() as db:
            db.execute("DELETE FROM sessions WHERE secret=?", (digest(bearer),))

    def snapshot(self, owner, device):
        with self.transaction(write=False) as db:
            self.guard(db, owner)
            user = db.execute(
                "SELECT * FROM owners WHERE id=? AND deleted=0", (owner,)
            ).fetchone()
            if not user:
                raise StoreError("unauthorized", 401)
            products = {
                r[0]
                for r in db.execute(
                    "SELECT product FROM purchases WHERE owner=? AND state!='Revoked'",
                    (owner,),
                )
            }
            entitlements = sorted(
                s for s in products if PRODUCTS[s]["kind"] == "permanent"
            )
            items = {
                r[0]
                for r in db.execute("SELECT item FROM spends WHERE owner=?", (owner,))
            }
            for product in entitlements:
                items.update(PRODUCTS[product].get("items", []))
            issued = self.now()
            latest = db.execute(
                "SELECT milliseconds FROM cursors WHERE name='voids'"
            ).fetchone()
            expires = (
                min(issued, latest[0] // 1000 if latest else issued)
                + security.WALLET_SECONDS
            )
            data = {
                "package": self.package,
                "realm": self.realm,
                "issued": issued,
                "expires": expires,
                "owner": owner,
                "device": device,
                "revision": user["revision"],
                "paid": user["balance"],
                "recoverable": bool(user["backed_up"]),
                "entitlements": entitlements,
                "items": sorted(items),
            }
        payload = json.dumps(data, sort_keys=True, separators=(",", ":"))
        signature = self.signing.sign(
            payload.encode(), padding.PKCS1v15(), hashes.SHA256()
        )
        return {"payload": payload, "signature": base64.b64encode(signature).decode()}

    def verify(self, owner, product, token):
        if (
            not isinstance(product, str)
            or product not in PRODUCTS
            or not isinstance(token, str)
            or not 1 <= len(token) <= 4096
        ):
            raise StoreError("invalid_product_or_token", 422)
        key = digest(token)
        # A response lost after consumption can be retried even after the platform
        # stops serving the token. Prior rows already have an authenticated owner.
        with self.transaction() as db:
            self.guard(db, owner, True)
            known = db.execute(
                "SELECT * FROM purchases WHERE token=?", (key,)
            ).fetchone()
            if known:
                if known["owner"] != owner or known["product"] != product:
                    raise StoreError("ownership_mismatch", 403)
                if known["state"] != "Granted":
                    return known["state"]
        receipt = self.platform.lookup(token) if not known else None
        if receipt is not None:
            if receipt.realm != self.realm:
                raise StoreError("receipt_realm_mismatch", 403)
            if (receipt.package, receipt.product, receipt.owner) != (
                self.package,
                product,
                owner,
            ):
                raise StoreError("ownership_mismatch", 403)
            if receipt.state == "PENDING":
                return "Pending"
            if receipt.state == "CANCELLED":
                return "Cancelled"
            if receipt.state != "PURCHASED":
                raise StoreError("verification_failed", 422)
        with self.transaction() as db:
            self.guard(db, owner, True)
            if db.execute("SELECT 1 FROM voids WHERE token=?", (key,)).fetchone():
                return "Revoked"
            row = db.execute("SELECT * FROM purchases WHERE token=?", (key,)).fetchone()
            if row and (row["owner"] != owner or row["product"] != product):
                raise StoreError("ownership_mismatch", 403)
            if not row:
                if receipt.finalized:
                    raise StoreError("settled_receipt_needs_reconciliation", 409)
                spec = PRODUCTS[product]
                prior = db.execute(
                    "SELECT 1 FROM purchases WHERE owner=? AND product=? AND state!='Revoked'",
                    (owner, product),
                ).fetchone()
                credit = (
                    0 if spec["kind"] == "permanent" and prior else spec["crystals"]
                )
                db.execute(
                    "INSERT INTO purchases(token,owner,product,credit,state,sealed,created) VALUES(?,?,?,?,?,?,?)",
                    (
                        key,
                        owner,
                        product,
                        credit,
                        "Granted",
                        self.seal.encrypt(token.encode()),
                        self.now(),
                    ),
                )
                db.execute(
                    "UPDATE owners SET balance=balance+?, revision=revision+1 WHERE id=?",
                    (credit, owner),
                )
        return self.settle(key)

    def settle(self, key):
        with self.transaction() as db:
            row = db.execute("SELECT * FROM purchases WHERE token=?", (key,)).fetchone()
            if row["state"] != "Granted" or row["lease_until"] > self.now():
                return row["state"]
            deadline = self.now() + 120
            db.execute(
                "UPDATE purchases SET lease_until=? WHERE token=?", (deadline, key)
            )
        consume = PRODUCTS[row["product"]]["kind"] == "consumable"
        try:
            self.platform.finalize(
                self.seal.decrypt(row["sealed"]).decode(), row["product"], consume
            )
        except StoreError:
            with self.transaction() as db:
                db.execute(
                    "UPDATE purchases SET lease_until=? WHERE token=? AND lease_until=?",
                    (self.now(), key, deadline),
                )
            return "Granted"  # Durable outbox. Recheck platform finalization on retry.
        with self.transaction() as db:
            state = "Consumed" if consume else "Acknowledged"
            db.execute(
                "UPDATE purchases SET state=?,sealed=NULL WHERE token=? AND state='Granted'",
                (state, key),
            )
            return db.execute(
                "SELECT state FROM purchases WHERE token=?", (key,)
            ).fetchone()[0]

    def spend(self, owner, item, request, expected_cost=None):
        spec = COSMETICS.get(item, {}) if isinstance(item, str) else {}
        if not isinstance(request, str) or not re.fullmatch("[a-f0-9]{32}", request):
            raise StoreError("invalid_request")
        if not spec or spec.get("unlock") or spec["cost"] <= 0:
            raise StoreError("item_unavailable", 422)
        with self.transaction() as db:
            self.guard(db, owner, True)
            prior = db.execute(
                "SELECT item FROM spend_requests WHERE owner=? AND request=?",
                (owner, request),
            ).fetchone()
            if prior and prior["item"] != item:
                raise StoreError("idempotency_conflict", 409)
            db.execute(
                "INSERT OR IGNORE INTO spend_requests VALUES(?,?,?)",
                (owner, request, item),
            )
            if db.execute(
                "SELECT 1 FROM spends WHERE owner=? AND item=?", (owner, item)
            ).fetchone():
                return "Granted"
            if expected_cost != spec["cost"] and not (
                expected_cost is None and self.realm == "mock"
            ):
                raise StoreError("price_changed", 409)
            debit = db.execute(
                "UPDATE owners SET balance=balance-?,revision=revision+1 WHERE id=? AND deleted=0 AND balance>=?",
                (spec["cost"], owner, spec["cost"]),
            )
            if not debit.rowcount:
                raise StoreError("insufficient_paid_balance", 409)
            db.execute(
                "INSERT INTO spends VALUES(?,?,?,?)",
                (owner, request, item, spec["cost"]),
            )
        return "Granted"

    def revoke(self, token):
        key = digest(token)
        with self.transaction() as db:
            db.execute("INSERT OR IGNORE INTO voids VALUES(?)", (key,))
            row = db.execute(
                "SELECT * FROM purchases WHERE token=? AND state!='Revoked'", (key,)
            ).fetchone()
            if not row:
                return
            db.execute(
                "UPDATE purchases SET state='Revoked',sealed=NULL WHERE token=?", (key,)
            )
            credit = row["credit"]
            # Duplicate permanent receipts represent one entitlement and one grant.
            if credit and PRODUCTS[row["product"]]["kind"] == "permanent":
                other = db.execute(
                    "SELECT token FROM purchases WHERE owner=? AND product=? AND state!='Revoked' LIMIT 1",
                    (row["owner"], row["product"]),
                ).fetchone()
                if other:
                    db.execute(
                        "UPDATE purchases SET credit=? WHERE token=?",
                        (credit, other[0]),
                    )
                    credit = 0
            db.execute(
                "UPDATE owners SET balance=balance-?,revision=revision+1 WHERE id=?",
                (credit, row["owner"]),
            )

    def reconcile(self, now_ms=None):
        end = now_ms or int(self.clock() * 1000)
        with self.transaction() as db:
            db.execute("DELETE FROM sessions WHERE expires<=?", (self.now(),))
            held = db.execute("SELECT 1 FROM meta WHERE name='restore_hold'").fetchone()
            waiting = [
                r[0]
                for r in db.execute(
                    "SELECT token FROM purchases WHERE state='Granted' AND lease_until<=? ORDER BY lease_until,created LIMIT 100",
                    (self.now(),),
                )
            ]
            last = db.execute(
                "SELECT milliseconds FROM cursors WHERE name='voids'"
            ).fetchone()
        window = 28 * 86400 * 1000
        if last and end - last[0] >= window:
            raise StoreError("void_history_gap_needs_operator_reconciliation", 503)
        start = max(end - window, (last[0] - 3600000) if last else end - window)
        for token in self.platform.voids(start, end):
            self.revoke(token)
        with self.transaction() as db:
            db.execute(
                "INSERT INTO cursors VALUES('voids',?) ON CONFLICT(name) DO UPDATE SET milliseconds=max(milliseconds,excluded.milliseconds)",
                (end,),
            )

        if not held:
            for key in waiting:
                self.settle(key)

    def erase_access(self, owner):
        with self.transaction() as db:
            self.guard(db, owner)
            if db.execute(
                "SELECT 1 FROM purchases WHERE owner=? AND state='Granted'", (owner,)
            ).fetchone():
                raise StoreError("settlement_pending", 409)
            db.execute("DELETE FROM sessions WHERE owner=?", (owner,))
            db.execute(
                "UPDATE owners SET recovery=NULL,deleted=1,revision=revision+1 WHERE id=?",
                (owner,),
            )
