"""Build-time gates for a publisher's Play licensing public key and checkout audience."""

import base64
import os


def checkout_key(audience):
    if audience not in ("license", "production"):
        raise ValueError("Unknown checkout audience")
    confirmation = (
        "VOLLEYWAKE_PLAY_LICENSE_TESTER_CONFIRMED"
        if audience == "license"
        else "VOLLEYWAKE_PRODUCTION_CHECKOUT_CONFIRMED"
    )
    if os.getenv(confirmation) != "1":
        raise ValueError(f"Publisher confirmation required via {confirmation}")
    return receipt_public_key()


def receipt_public_key():
    from cryptography.hazmat.primitives.asymmetric.rsa import RSAPublicKey
    from cryptography.hazmat.primitives.serialization import load_der_public_key

    value = "".join(os.getenv("VOLLEYWAKE_PLAY_PUBLIC_KEY", "").split())
    try:
        key = load_der_public_key(base64.b64decode(value, validate=True))
    except ValueError as error:
        raise ValueError(
            "The app's Base64 Play licensing public key is required"
        ) from error
    if not isinstance(key, RSAPublicKey) or key.key_size < 2048:
        raise ValueError("Expected a Play RSA public key of at least 2048 bits")
    return value
