"""Validate the public verifier settings before a separate authorized license-tester build."""

import configparser
import ipaddress
import json
import os
import re
from urllib.parse import urlsplit


def check_license_config(root):
    if os.getenv("VOLLEYWAKE_PLAY_LICENSE_TESTER_CONFIRMED") != "1":
        raise ValueError(
            "The license-test build requires a confirmed Play license-testing account."
        )
    config = configparser.ConfigParser(interpolation=None)
    with (root / "resources/store/service.cfg").open(encoding="utf-8-sig") as source:
        config.read_file(source)
    origin = json.loads(config.get("verifier", "origin"))
    key = json.loads(config.get("verifier", "public_key"))
    parsed = urlsplit(origin)
    if (
        parsed.scheme != "https"
        or not parsed.hostname
        or parsed.username
        or parsed.password
        or parsed.path not in ("", "/")
        or parsed.query
        or parsed.fragment
    ):
        raise ValueError("A deployed verifier HTTPS origin is required.")
    host = parsed.hostname.rstrip(".").lower()
    reserved = (
        "localhost",
        "invalid",
        "example",
        "test",
        "example.org",
        "example.net",
        "example.com",
    )
    if parsed.port == 0 or any(
        host == name or host.endswith("." + name) for name in reserved
    ):
        raise ValueError("Public verifier host required for a store license test.")
    try:
        address = ipaddress.ip_address(host)
    except ValueError:
        address = None
    if address is None and (
        not re.fullmatch(r"[a-z0-9.-]+", host)
        or "." not in host
        or any(
            not re.fullmatch(r"[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?", label)
            for label in host.split(".")
        )
    ):
        raise ValueError("Public verifier hostname required.")
    if address and not address.is_global:
        raise ValueError("Public verifier host required for a store license test.")
    if not re.fullmatch(
        r"-----BEGIN PUBLIC KEY-----\s+[A-Za-z0-9+/=\s]+-----END PUBLIC KEY-----\s*",
        key,
    ):
        raise ValueError("A public verifier PEM is required.")
    from cryptography.hazmat.primitives import serialization
    from cryptography.hazmat.primitives.asymmetric.rsa import RSAPublicKey

    public = serialization.load_pem_public_key(key.encode("ascii"))
    if not isinstance(public, RSAPublicKey) or public.key_size < 2048:
        raise ValueError("An RSA verification key of at least 2048 bits is required.")
    if config.get("verifier", "realm", fallback="") != '"license"':
        raise ValueError("Pinned license realm required.")
