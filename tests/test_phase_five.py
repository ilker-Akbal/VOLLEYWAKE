import copy
import json
import unittest
from pathlib import Path

from tools.admob.config_gate import DEMO, validate
from tools.revenue import scenario

ROOT = Path(__file__).resolve().parents[1]


class BuildPolicy(unittest.TestCase):
    def setUp(self):
        self.config = json.loads((ROOT / "tools/admob/config.json").read_text())

    def test_variants(self):
        self.assertEqual(validate(self.config, "adfree"), "disabled")
        self.assertEqual(validate(self.config, "adtest"), "demo-only")
        self.assertEqual(validate(self.config, "production"), "disabled")

    def test_empty_production_configuration_is_adfree(self):
        self.assertEqual(validate({}, "production"), "disabled")
        with self.assertRaises(ValueError):
            validate({}, "adtest")

    def test_official_platform_units_match_runtime(self):
        runtime = (ROOT / "scripts/ads/admob_provider.gd").read_text()
        self.assertIn('ump.call("rewardedUnit")', runtime)
        for platform in ("android", "ios"):
            self.assertEqual(DEMO[platform + "_rewarded_unit"], self.config["test"][platform + "_rewarded_unit"])
            self.assertNotIn(DEMO[platform + "_rewarded_unit"], runtime)

    def test_swapping_identifiers_blocks_test_build(self):
        self.config["test"]["android_app_id"] = DEMO["ios_app_id"]
        with self.assertRaises(ValueError):
            validate(self.config, "adtest")

    def test_demo_publisher_blocked_in_production(self):
        for field, value in DEMO.items():
            settings = copy.deepcopy(self.config)
            settings["production"][field] = value
            with self.assertRaises(ValueError):
                validate(settings, "production")

    def test_release_gate(self):
        self.config["production"]["release_enabled"] = True
        with self.assertRaises(ValueError):
            validate(self.config, "production")


class Revenue(unittest.TestCase):
    def test_impressions_and_rewards(self):
        result = scenario(100, 2, 0.5, 0.8, 3, 10, 0.75, 0.5)
        self.assertEqual(result["impressions"], 400)
        self.assertEqual(result["completed_rewards"], 300)
        self.assertAlmostEqual(result["estimated_gross"], 1.2)

    def test_uncompleted_impressions(self):
        self.assertEqual(scenario(1000, 1, 1, 1, 2, 1, 0)["estimated_gross"], 2)

    def test_no_fill(self):
        self.assertEqual(scenario(500, 2, 1, 0, 9, 1, 1)["estimated_gross"], 0)

    def test_invalid_inputs(self):
        for args in [
            (1, 1, 1, 2, 2, 1, 1),
            (1, -1, 1, 1, 2, 1, 1),
            (1, 1, 1, 1, float("nan"), 1, 1),
        ]:
            with self.assertRaises(ValueError):
                scenario(*args)
