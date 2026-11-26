"""Device proof over the exact request bytes. Only public device keys enter the ledger."""

import base64
import hashlib
import re
from contextvars import ContextVar

from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec

from .play import StoreError

active_session = ContextVar("commerce_session", default=None)
SESSION_SECONDS = 7 * 86400
WALLET_SECONDS = 72 * 3600
WORKER_SECONDS = 15 * 60


def device_key(encoded, expected):
    try:
        der = base64.b64decode(encoded, validate=True)
        key = serialization.load_der_public_key(der)
        if not isinstance(key, ec.EllipticCurvePublicKey) or not isinstance(
            key.curve, ec.SECP256R1
        ):
            raise TypeError
        if hashlib.sha256(der).hexdigest() != expected:
            raise ValueError
        return key
    except (TypeError, ValueError):
        raise StoreError("invalid_device_key", 403) from None


def verify_proof(key, realm, route, bearer, raw, headers, now):
    stamp = headers.get("x-store-time", "")
    nonce = headers.get("x-store-nonce", "")
    if not re.fullmatch(r"[0-9]{10}", stamp) or abs(now - int(stamp)) > 90:
        raise StoreError("device_proof_required", 401)
    if not re.fullmatch(r"[0-9a-f]{32}", nonce):
        raise StoreError("device_proof_required", 401)
    message = "\n".join(
        (
            "VOLLEYWAKE/1",
            realm,
            route,
            hashlib.sha256(bearer.encode()).hexdigest(),
            hashlib.sha256(raw).hexdigest(),
            stamp,
            nonce,
        )
    )
    try:
        signature = base64.b64decode(headers.get("x-store-proof", ""), validate=True)
        key.verify(signature, message.encode(), ec.ECDSA(hashes.SHA256()))
    except (ValueError, InvalidSignature):
        raise StoreError("device_proof_required", 401) from None
    return nonce
