"""Measure a private, disposable mock ledger on Linux. Run with container networking disabled."""

import json
import resource
import secrets
import sqlite3
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from cryptography.fernet import Fernet
from cryptography.hazmat.primitives.asymmetric import rsa

from backend.catalog import COSMETICS
from backend.ledger import Ledger, digest
from backend.play import PACKAGE, Receipt


class Fixture:
    def __init__(self):
        self.receipts = {}

    def lookup(self, token):
        return self.receipts[token]

    def finalize(self, *_):
        return None


def main():
    with tempfile.TemporaryDirectory() as folder:
        start, cpu = time.perf_counter(), time.process_time()
        platform = Fixture()
        db_path = Path(folder) / "ledger.sqlite3"
        ledger = Ledger(
            db_path,
            Fernet.generate_key(),
            rsa.generate_private_key(public_exponent=65537, key_size=2048),
            platform,
        )
        owners, orders = [], []
        for i in range(250):
            account = ledger.session(digest(str(i)))
            owner = account["owner"]
            ledger.confirm_backup(owner, account["recovery"])
            owners.append(owner)
            for _ in range(8):
                token = secrets.token_hex(32)
                platform.receipts[token] = Receipt(
                    PACKAGE, "crystals_100", owner, "PURCHASED"
                )
                orders.append((owner, token))
        with ThreadPoolExecutor(4) as writers:

            def grant(order):
                return ledger.verify(order[0], "crystals_100", order[1])

            assert all(state == "Consumed" for state in writers.map(grant, orders))
            item = min(
                (k for k, v in COSMETICS.items() if v["cost"] and not v["unlock"]),
                key=lambda k: COSMETICS[k]["cost"],
            )
            cost = COSMETICS[item]["cost"]

            def spend(owner):
                return ledger.spend(owner, item, secrets.token_hex(16), cost)

            assert all(state == "Granted" for state in writers.map(spend, owners))
            list(writers.map(ledger.revoke, [token for _, token in orders[::8]]))
        with ledger.transaction(False) as db:
            assert db.execute("PRAGMA integrity_check").fetchone()[0] == "ok"
            paid = db.execute("SELECT sum(balance) FROM owners").fetchone()[0]
            assert paid == len(owners) * (700 - cost)
        print(
            json.dumps(
                {
                    "scope": "offline SQLite WAL; synthetic platform in network-isolated Linux container",
                    "sqlite": sqlite3.sqlite_version,
                    "writer_threads": 4,
                    "owners": len(owners),
                    "receipts": len(orders),
                    "spends": len(owners),
                    "refunds": len(owners),
                    "ending_balance": paid,
                    "elapsed_seconds": round(time.perf_counter() - start, 3),
                    "process_cpu_seconds": round(time.process_time() - cpu, 3),
                    "peak_rss_kib": resource.getrusage(resource.RUSAGE_SELF).ru_maxrss,
                    "data_bytes": sum(
                        f.stat().st_size for f in db_path.parent.iterdir()
                    ),
                    "integrity": "ok",
                },
                indent=2,
            )
        )


if __name__ == "__main__":
    main()
