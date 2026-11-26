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
