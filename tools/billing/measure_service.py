"""Measure ordinary signed wallet reads against the local mock Compose deployment."""

import argparse
import base64
import hashlib
import json
import math
import secrets
import subprocess
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import requests
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec, padding


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--ca", type=Path, required=True)
    p.add_argument("--public", type=Path, required=True)
    p.add_argument("--out", type=Path, required=True)
    p.add_argument("--port", type=int, default=18443)
    p.add_argument("--project", default="volleywake-rc")
    args = p.parse_args()
    base = f"https://localhost:{args.port}"
    assert (
        requests.get(base + "/readyz", verify=str(args.ca), timeout=4).json()["realm"]
        == "mock"
    )
    wallet_key = serialization.load_pem_public_key(args.public.read_bytes())
    private = ec.generate_private_key(ec.SECP256R1())
    public = private.public_key().public_bytes(
        serialization.Encoding.DER, serialization.PublicFormat.SubjectPublicKeyInfo
    )
    local = threading.local()

    def post(route, body, token=""):
        if not hasattr(local, "session"):
            local.session = requests.Session()
            local.session.trust_env = False
        raw = json.dumps(body, separators=(",", ":")).encode()
        nonce, stamp = secrets.token_hex(16), str(int(time.time()))
        message = "\n".join(
            (
                "VOLLEYWAKE/1",
                "mock",
                route,
                hashlib.sha256(token.encode()).hexdigest(),
                hashlib.sha256(raw).hexdigest(),
                stamp,
                nonce,
            )
        )
        signature = private.sign(message.encode(), ec.ECDSA(hashes.SHA256()))
        headers = {
            "Content-Type": "application/json",
            "X-Store-Time": stamp,
            "X-Store-Nonce": nonce,
            "X-Store-Proof": base64.b64encode(signature).decode(),
        }
        if token:
            headers["Authorization"] = "Bearer " + token
        reply = local.session.post(
            base + "/v1/" + route,
            data=raw,
            headers=headers,
            verify=str(args.ca),
            timeout=8,
        )
        reply.raise_for_status()
        return reply.json()

    def inspect(service, command):
        return subprocess.check_output(
            [
                "docker",
                "exec",
                args.project + "-" + service + "-1",
                "sh",
                "-c",
                command,
            ],
            text=True,
        ).strip()

    def cpu():
        return int(
            inspect("api", "awk '/^usage_usec / {print $2}' /sys/fs/cgroup/cpu.stat")
        )

    device = hashlib.sha256(public).hexdigest()
    account = post(
        "create", {"public": base64.b64encode(public).decode(), "device": device}
    )
    token = account["session"]
    post("confirm-backup", {"recovery": account["recovery"]}, token)

    def read(_):
        began = time.perf_counter()
        envelope = post("wallet", {}, token)["wallet"]
        wallet_key.verify(
            base64.b64decode(envelope["signature"]),
            envelope["payload"].encode(),
            padding.PKCS1v15(),
            hashes.SHA256(),
        )
        data = json.loads(envelope["payload"])
        assert (
            data["owner"] == account["owner"]
            and data["device"] == device
            and data["realm"] == "mock"
        )
        return 1000 * (time.perf_counter() - began)

    trials = []
    for clients, total in ((1, 12), (4, 60)):
        c0 = cpu()
        start = time.perf_counter()
        with ThreadPoolExecutor(clients) as pool:
            times = sorted(pool.map(read, range(total)))
        elapsed = time.perf_counter() - start
        used = (cpu() - c0) / 1e6
        trials.append(
            {
                "clients": clients,
                "verified_wallets": total,
                "seconds": round(elapsed, 3),
                "requests_per_second": round(total / elapsed, 1),
                "p50_ms": round(times[math.ceil(total * 0.50) - 1], 1),
                "p95_ms": round(times[math.ceil(total * 0.95) - 1], 1),
                "api_cpu_seconds": round(used, 3),
            }
        )
    memory = {
        s: int(inspect(s, "cat /sys/fs/cgroup/memory.current"))
        for s in ("api", "worker", "proxy", "monitor")
    }
    data = {
        "runtime": inspect("api", "uname -sm"),
        "python": inspect("api", "python -V"),
        "sqlite": inspect(
            "api", "python -c 'import sqlite3; print(sqlite3.sqlite_version)'"
        ),
        "tls_trust": "local Caddy CA; verified hostname localhost",
        "trials": trials,
        "memory_current_bytes": memory,
        "api_memory_peak_bytes": int(inspect("api", "cat /sys/fs/cgroup/memory.peak")),
        "data_kib": int(inspect("api", "du -sk /var/lib/commerce/mock").split()[0]),
    }
    post("logout", {}, token)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(data, indent=2) + "\n", encoding="utf8")
    print(json.dumps(data))


if __name__ == "__main__":
    main()
