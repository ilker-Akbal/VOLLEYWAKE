"""Run versioned migrations under the writer lock, including metadata and key pinning."""

import hashlib
import sqlite3
from contextlib import closing

from cryptography.hazmat.primitives import serialization

VERSION = 2


def migrate(ledger, original, encryption, adopt_legacy):
    with closing(sqlite3.connect(ledger.database, timeout=5)) as db:
        db.execute("PRAGMA journal_mode=WAL")
    with ledger.transaction() as db:
        version = db.execute("PRAGMA user_version").fetchone()[0]
        if version > VERSION:
            raise ValueError("database schema is newer than this service")
        if version == 0:
            legacy = db.execute(
                "SELECT 1 FROM sqlite_master WHERE name='owners'"
            ).fetchone()
            if legacy and not (adopt_legacy and ledger.realm != "production"):
                raise ValueError("legacy database requires explicit offline adoption")
            for statement in original.split(";"):
                if statement.strip() and "journal_mode" not in statement:
                    db.execute(statement)
            if "backed_up" not in {
                r[1] for r in db.execute("PRAGMA table_info(owners)")
            }:
                db.execute(
                    "ALTER TABLE owners ADD COLUMN backed_up INTEGER NOT NULL DEFAULT 0"
                )
            db.execute("PRAGMA user_version=1")
        if version < 2:
            db.execute("DELETE FROM sessions")
            db.execute(
                "ALTER TABLE sessions ADD COLUMN expires INTEGER NOT NULL DEFAULT 0"
            )
            db.execute(
                "ALTER TABLE sessions ADD COLUMN public TEXT NOT NULL DEFAULT ''"
            )
            db.execute(
                "ALTER TABLE purchases ADD COLUMN lease_until INTEGER NOT NULL DEFAULT 0"
            )
            db.execute("CREATE TABLE meta (name TEXT PRIMARY KEY, value TEXT NOT NULL)")
            db.execute(
                "CREATE TABLE proofs (device TEXT, nonce TEXT, expires INTEGER NOT NULL, PRIMARY KEY(device,nonce))"
            )
            db.execute("CREATE INDEX proof_expiry ON proofs(expires)")
            db.execute("CREATE INDEX session_owner ON sessions(owner)")
            db.execute("CREATE INDEX session_expiry ON sessions(expires)")
            db.execute(
                "CREATE INDEX outbox_work ON purchases(state,lease_until,created)"
            )
            db.execute("PRAGMA user_version=2")
        public = ledger.signing.public_key().public_bytes(
            serialization.Encoding.DER, serialization.PublicFormat.SubjectPublicKeyInfo
        )
        for name, value in (
            ("realm", ledger.realm),
            ("signing", hashlib.sha256(public).hexdigest()),
            ("outbox", hashlib.sha256(encryption).hexdigest()),
        ):
            db.execute("INSERT OR IGNORE INTO meta VALUES(?,?)", (name, value))
            if (
                db.execute("SELECT value FROM meta WHERE name=?", (name,)).fetchone()[0]
                != value
            ):
                raise ValueError("database realm or key identity mismatch")
