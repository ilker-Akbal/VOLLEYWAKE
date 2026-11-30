"""Validate provider identity and require two independent switches for live ads."""

import argparse
import json
import os
import re
from pathlib import Path

DEMO = {
    "android_app_id": "ca-app-pub-3940256099942544~3347511713",
    "android_rewarded_unit": "ca-app-pub-3940256099942544/5224354917",
    "ios_app_id": "ca-app-pub-3940256099942544~1458002511",
    "ios_rewarded_unit": "ca-app-pub-3940256099942544/1712485313",
}


def read_config():
    override = os.getenv("GERIGONDER_AD_CONFIG")
    path = Path(override) if override else Path(__file__).with_name("config.json")
    if not override and not path.is_file():
        return {}
    return json.loads(path.read_text(encoding="utf-8-sig"))


def validate(settings, variant, enable_live=False):
    if not isinstance(settings, dict) or not isinstance(
        settings.get("production", {}), dict
    ):
        raise ValueError("Invalid advertising configuration")  # noqa: TRY004 - configuration validation API
    if variant not in ("adfree", "adtest", "verification", "production"):
        raise ValueError("Unknown variant")
    if (variant in ("verification", "adtest") or "test" in settings) and settings.get(
        "test"
    ) != DEMO:
        raise ValueError(
            "Only the four official Google demo identifiers are permitted in ad-test."
        )
    production = settings.get("production", {})
    for field in (*DEMO, "android_banner_unit", "android_interstitial_unit"):
        value = production.get(field, "")
        separator = "~" if field.endswith("app_id") else "/"
        if value and (
            not re.fullmatch(r"ca-app-pub-[0-9]{16}" + separator + r"[0-9]{10}", value)
            or value.startswith("ca-app-pub-3940256099942544")
        ):
            raise ValueError("Invalid production " + field)
    enabled = production.get("release_enabled", False)
    if type(enabled) is not bool:
        raise ValueError("release_enabled must be a boolean")
    if enable_live and (variant != "production" or not enabled):
        raise ValueError(
            "Explicit opt-in and production configuration are both required"
        )
    if variant == "production" and enabled:
        app = production.get("android_app_id", "")
        unit = production.get("android_rewarded_unit", "")
        units = [unit, production.get("android_banner_unit",""), production.get("android_interstitial_unit","")]
        if (
            not enable_live
            or not app
            or not unit
            or len(set(units)) != 3
            or any(unit_id.split("/")[0] != app.split("~")[0] for unit_id in units)
        ):
            raise ValueError(
                "Live production requires matching publisher IDs and explicit opt-in"
            )
        return "publisher"
    return "demo-only" if variant in ("adtest", "verification") else "disabled"


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--variant",
        choices=["adfree", "adtest", "verification", "production"],
        required=True,
    )
    parser.add_argument("--enable-live", action="store_true")
    args = parser.parse_args()
    print(validate(read_config(), args.variant, args.enable_live))
