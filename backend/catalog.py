"""Catalog shared with the Godot assets shipped in this checkout."""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PRODUCTS = json.loads((ROOT / "resources/store/products.json").read_text("utf8"))
COSMETICS = json.JSONDecoder().raw_decode(
    (ROOT / "resources/balance/economy.tres")
    .read_text("utf8")
    .split("cosmetics = ", 1)[1]
)[0]


def validate():
    consumables = {f"crystals_{n}": n for n in (100, 550, 1200, 2500, 5500, 12000)}
    if set(PRODUCTS) != set(consumables) | {"remove_ads", "starter_pack"}:
        raise ValueError("unexpected Play catalog")
    for sku, count in consumables.items():
        if PRODUCTS[sku] != {"kind": "consumable", "crystals": count}:
            raise ValueError("invalid crystal grant")
    for sku in ("remove_ads", "starter_pack"):
        spec = PRODUCTS[sku]
        if spec["kind"] != "permanent" or spec["entitlement"] != sku:
            raise ValueError("invalid permanent product")
    if (
        PRODUCTS["remove_ads"]["crystals"] != 0
        or PRODUCTS["starter_pack"]["crystals"] != 250
    ):
        raise ValueError("invalid permanent product grant")
    if set(PRODUCTS["starter_pack"]["items"]) != {
        k for k, v in COSMETICS.items() if v["unlock"] == "starter_pack"
    }:
        raise ValueError("starter catalog disagreement")


validate()
