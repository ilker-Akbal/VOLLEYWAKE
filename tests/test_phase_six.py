import copy
import json
import unittest
from pathlib import Path
from unittest.mock import patch

from tools.admob.config_gate import validate
from tools.android_qa import surface_intervals

ROOT = Path(__file__).resolve().parents[1]


class Release(unittest.TestCase):
    def setUp(self):
        self.config = json.loads((ROOT / "tools/admob/config.json").read_text())

    def test_verification_is_demo_only(self):
        self.assertEqual(validate(self.config, "verification"), "demo-only")
        broken = copy.deepcopy(self.config)
        broken["test"]["android_rewarded_unit"] = ""
        with self.assertRaises(ValueError):
            validate(broken, "verification")

    def test_live_switch_mismatch(self):
        for kind in ("verification", "adtest", "adfree", "production"):
            with self.assertRaises(ValueError):
                validate(self.config, kind, True)
        self.config["production"]["release_enabled"] = True
        for flag in (False, True):
            with self.assertRaises(ValueError):
                validate(self.config, "production", flag)

    def test_explicit_gate_checks_publisher_pair(self):
        # Symbolic fixtures exercise pairing in isolation from numeric format validation.
        production = {
            "release_enabled": True,
            "android_app_id": "owner~app",
            "android_banner_unit": "owner/banner",
            "android_interstitial_unit": "owner/interstitial",
            "android_rewarded_unit": "different/unit",
        }
        with patch("tools.admob.config_gate.re.fullmatch", return_value=True):
            with self.assertRaises(ValueError):
                validate({"production": production}, "production", True)
            production["android_rewarded_unit"] = "owner/unit"
            self.assertEqual(
                validate({"production": production}, "production", True), "publisher"
            )

    def test_malformed_configuration_refused(self):
        for value in ("false", 1, None):
            self.config["production"]["release_enabled"] = value
            with self.assertRaises(ValueError):
                validate(self.config, "production")

    def test_release_sources_have_no_debug_implementation(self):
        native = ROOT / "tools/admob/native"
        for path in [
            native / "ConsentGate.java",
            native / "release/ConsentParameters.java",
        ]:
            self.assertNotIn("ConsentDebugSettings", path.read_text())
            self.assertNotIn("geri_ump_eea", path.read_text())
        self.assertIn(
            "ConsentDebugSettings",
            (native / "debug/ConsentParameters.java").read_text(),
        )
        policy = (ROOT / "scripts/ads/ad_policy.gd").read_text()
        self.assertIn('OS.has_feature("release_verify")', policy)
        self.assertIn('OS.has_feature("production_ads")', policy)
        self.assertNotIn("ca-app-pub-", policy)

    def test_surface_samples_ignore_empty_pending_and_duplicates(self):
        self.assertIsNone(surface_intervals("16666667\n0 0 0"))
        s = surface_intervals(
            "1 1000000 1\n2 11000000 2\n2 11000000 2\n3 21000000 3\n0 9223372036854775807 0"
        )
        self.assertEqual(s["n"], 2)
        self.assertEqual(s["mean_fps"], 100)
        self.assertEqual(s["max_ms"], 10)
