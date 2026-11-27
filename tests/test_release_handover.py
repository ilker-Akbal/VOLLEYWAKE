"""Publisher inputs, local StoreKit inventory, native strings and default privacy."""

import copy
import json
import plistlib
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/ios"))
sys.path.insert(0, str(ROOT / "tools/release"))
import build as apple
from publisher_config import validate, validate_links


class ReleaseInputs(unittest.TestCase):
    def test_apple_catalog(self):
        catalog = json.loads(
            (ROOT / "resources/store/products.json").read_text(encoding="utf8")
        )
        products = json.loads(
            (ROOT / "tools/ios/VolleyWake.storekit").read_text(encoding="utf8")
        )["products"]
        self.assertEqual(len(products), 8)
        self.assertEqual(set(catalog), {p["productID"] for p in products})
        for product in products:
            row = catalog[product["productID"]]
            self.assertEqual(row["suggested_usd"], product["displayPrice"])
            self.assertEqual(
                product["type"], "Consumable" if row["crystals"] else "NonConsumable"
            )
            self.assertEqual(
                {l["locale"] for l in product["localizations"]}, {"tr_TR", "en_US"}
            )
            for loc in product["localizations"]:
                self.assertEqual(loc["displayName"], row[loc["locale"][:2]]["name"])
                self.assertTrue(
                    0 < len(loc["description"]) <= 45
                    and 2 <= len(loc["displayName"]) <= 30
                )
        self.assertEqual(
            catalog["starter_pack"]["items"], ["core_starter", "trail_starter"]
        )

    def test_android_publisher_gates(self):
        sample = json.loads(
            (ROOT / "tools/release/android.publisher.example.json").read_text()
        )
        with tempfile.TemporaryDirectory() as tmp:
            base = Path(tmp)
            with self.assertRaises(ValueError):
                validate(sample, base)
            key = base / "fixture.p12"
            key.touch()  # Only exercises input validation. Signing is a separate certificate check.
            cfg = dict(
                sample,
                enable_billing=False,
                enable_ads=False,
                keystore=key.name,
                alias="publisher",
                privacy_url="https://policy.release-fixture.dev/policy",
                support_email="support@release-fixture.dev",
            )
            self.assertEqual(validate(cfg, base)[2], key)
            for patch in (
                {"enable_billing": None},
                {"version_code": 12},
                {"alias": "local-verification"},
                {"privacy_url": "http://localhost/"},
                {"support_email": "invalid"},
                {"keystore": "missing"},
                {"enable_ads": True},
                {"enable_billing": True, "play_public_key": "invalid"},
            ):
                with self.subTest(field=list(patch)), self.assertRaises(ValueError):
                    validate(dict(cfg, **patch), base)
            publisher = "ca-app-pub-" + "1" * 16
            same_unit = {
                "android_app_id": publisher + "~" + "1" * 10,
                **{
                    k: publisher + "/" + "2" * 10
                    for k in (
                        "android_rewarded_unit",
                        "android_interstitial_unit",
                        "android_banner_unit",
                    )
                },
            }
            with self.assertRaises(ValueError):
                validate(dict(cfg, enable_ads=True, admob=same_unit), base)
            bad = copy.deepcopy(cfg)
            bad["admob"]["android_app_id"] = apple.DEMO["app_id"]
            with self.assertRaises(ValueError):
                validate(bad, base)

    def test_ios_modes(self):
        cfg = json.loads((ROOT / "tools/ios/publisher.example.json").read_text())
        with self.assertRaises(ValueError):
            apple.inputs(cfg, "simulator")
        cfg.update(
            bundle_id="invalid.fixture.contract", enable_billing=True, enable_ads=True
        )
        self.assertEqual(apple.inputs(cfg, "simulator")[1], apple.DEMO)
        with self.assertRaises(ValueError):
            apple.inputs(cfg, "distribution")
        cfg.update(
            team_id="A" * 10,
            privacy_url="https://policy.release-fixture.dev/policy",
            support_email="support@release-fixture.dev",
        )
        with self.assertRaises(ValueError):
            apple.inputs(dict(cfg, admob=apple.DEMO), "distribution")
        with self.assertRaises(ValueError):
            apple.inputs(dict(cfg, uses_tracking=True), "distribution")
        self.assertTrue(
            apple.inputs(dict(cfg, enable_ads=False), "distribution")[0]["privacy"]
        )
        with self.assertRaises(ValueError):
            validate_links("https://example.com", "support@example.com")

    def test_native_privacy_and_localizations(self):
        priv = plistlib.loads((ROOT / "tools/ios/PrivacyInfo.xcprivacy").read_bytes())
        self.assertFalse(priv["NSPrivacyTracking"])
        self.assertEqual(
            {
                r["NSPrivacyAccessedAPITypeReasons"][0]
                for r in priv["NSPrivacyAccessedAPITypes"]
            },
            {"C617.1", "35F9.1", "E174.1"},
        )
        ids = json.loads((ROOT / "tools/ios/skadnetworks.json").read_text())
        self.assertEqual(len(set(ids)), len(ids))
        self.assertTrue(all(id.endswith(".skadnetwork") for id in ids))
        for lang in ("en", "tr"):
            self.assertIn(
                "VOLLEYWAKE",
                (ROOT / f"tools/ios/{lang}.lproj/InfoPlist.strings").read_text(
                    encoding="utf8"
                ),
            )
            self.assertIn(
                "NSUserTrackingUsageDescription",
                (ROOT / f"tools/ios/{lang}.lproj/Tracking.strings").read_text(
                    encoding="utf8"
                ),
            )
