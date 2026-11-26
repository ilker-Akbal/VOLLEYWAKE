"""Encrypted point-in-time database and service identity backups for a small single host."""

import argparse
import io
import json
import os
import sqlite3
import tempfile
import zipfile
from contextlib import closing
from pathlib import Path

from cryptography.fernet import Fernet

from .server import REALMS, load

KEY_FILES = ("identity.json", "outbox.key", "verifier.private", "verifier-public.pem")
MEMBERS = {"ledger.sqlite3", *KEY_FILES}
LIMIT = 128 * 1024 * 1024


def write_new(path, data):
    with path.open("xb") as output:
        os.chmod(path, 0o600)
        output.write(data)
        output.flush()
        os.fsync(output.fileno())


def persist_new(path, data):
    # A crash cannot leave a partially published archive. Hard links refuse replacement.
    with tempfile.TemporaryDirectory(dir=path.parent) as temp:
        staged = Path(temp) / "archive"
        write_new(staged, data)
        os.link(staged, path)


def backup(data, keys, realm, wrapping, archive):
    cipher = Fernet(wrapping.read_bytes().strip())
    ledger = load(data, keys, realm, offline=True)
    if wrapping.read_bytes().strip() == (keys / "outbox.key").read_bytes().strip():
        raise ValueError("use a separate backup key")
    with tempfile.TemporaryDirectory(dir=archive.parent) as temp:
        snapshot = Path(temp) / "ledger.sqlite3"
        with (
            closing(sqlite3.connect(ledger.database)) as live,
            closing(sqlite3.connect(snapshot)) as copy,
        ):
            live.backup(copy, pages=256)
            if copy.execute("PRAGMA integrity_check").fetchone()[0] != "ok":
                raise ValueError("snapshot integrity failure")
        if (
            snapshot.stat().st_size + sum((keys / f).stat().st_size for f in KEY_FILES)
            > LIMIT
        ):
            raise ValueError("backup size limit exceeded")
        stream = io.BytesIO()
        with zipfile.ZipFile(stream, "w", zipfile.ZIP_DEFLATED) as z:
            z.write(snapshot, snapshot.name)
            for name in KEY_FILES:
                z.write(keys / name, name)
        persist_new(archive, cipher.encrypt(stream.getvalue()))


def restore(archive, wrapping, target, realm):
    if target.exists() or archive.stat().st_size > 2 * LIMIT:
        raise ValueError("restore requires a fresh target and bounded archive")
    sealed = Fernet(wrapping.read_bytes().strip()).decrypt(archive.read_bytes())
    with tempfile.TemporaryDirectory(dir=target.parent) as work:
        stage = Path(work) / "restored"
        keys, data = stage / "keys" / realm, stage / "data" / realm
        for path in (keys, data):
            path.mkdir(parents=True, mode=0o700)
        with zipfile.ZipFile(io.BytesIO(sealed)) as z:
            if (
                len(z.infolist()) != len(MEMBERS)
                or set(z.namelist()) != MEMBERS
                or sum(e.file_size for e in z.infolist()) > LIMIT
            ):
                raise ValueError("invalid backup contents")
            for name in MEMBERS:
                write_new(
                    (data if name == "ledger.sqlite3" else keys) / name, z.read(name)
                )
        if json.loads((keys / "identity.json").read_bytes())["realm"] != realm:
            raise ValueError("restore realm mismatch")
        ledger = load(data, keys, realm, offline=True)
        with ledger.transaction() as db:
            if (
                db.execute("PRAGMA integrity_check").fetchone()[0] != "ok"
                or db.execute("PRAGMA foreign_key_check").fetchone()
            ):
                raise ValueError("restore integrity failure")
            db.execute("DELETE FROM sessions")
            db.execute("DELETE FROM proofs")
            db.execute("INSERT OR REPLACE INTO meta VALUES('restore_hold','1')")
        stage.rename(target)


def release(data, keys, realm, evidence):
    if not evidence.is_file() or not evidence.stat().st_size:
        raise ValueError("dated reconciliation record required")
    import hashlib

    ledger = load(data, keys, realm, offline=True)
    with ledger.transaction() as db:
        if not db.execute("SELECT 1 FROM meta WHERE name='restore_hold'").fetchone():
            raise ValueError("restore hold required")
        last = db.execute(
            "SELECT milliseconds FROM cursors WHERE name='voids'"
        ).fetchone()
        if not last or not 0 <= ledger.now() - last[0] // 1000 <= 900:
            raise ValueError("worker must catch up before release")
        db.execute(
            "INSERT OR REPLACE INTO meta VALUES('restore_review',?)",
            (hashlib.sha256(evidence.read_bytes()).hexdigest(),),
        )
        db.execute("DELETE FROM meta WHERE name='restore_hold'")


def main():
    os.umask(0o077)
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("action", choices=("keygen", "backup", "restore", "release"))
    p.add_argument("--realm", choices=REALMS, default="mock")
    p.add_argument("--key", type=Path)
    p.add_argument("--archive", type=Path)
    p.add_argument("--root", type=Path, default=Path("/var/lib/commerce"))
    p.add_argument("--secrets", type=Path, default=Path("/run/commerce"))
    p.add_argument("--target", type=Path)
    p.add_argument("--review", type=Path)
    args = p.parse_args()
    if args.action != "release" and not args.key:
        p.error("the wrapping key path is required")
    data, keys = args.root / args.realm, args.secrets / args.realm
    if args.action == "keygen":
        write_new(args.key, Fernet.generate_key())
    elif args.action == "backup" and args.archive:
        backup(data, keys, args.realm, args.key, args.archive)
    elif args.action == "restore" and args.archive and args.target:
        restore(args.archive, args.key, args.target, args.realm)
    elif args.action == "release" and args.review:
        release(data, keys, args.realm, args.review)
    else:
        p.error("required action paths missing")


if __name__ == "__main__":
    main()
