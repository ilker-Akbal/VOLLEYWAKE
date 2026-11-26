"""License gates, locked Android dependencies and release asset isolation."""

import base64
import configparser
import importlib.util
import io
import os
import subprocess
import tempfile
import unittest
import zipfile
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]


def module(name, path):
    spec = importlib.util.spec_from_file_location(name, ROOT / path)
    result = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(result)
    return result


GATE = module("volley_gate", "tools/billing/export_gate.py")
INSPECT = module("volley_inspector", "tools/admob/inspect_apk.py")


class BillingExportTest(unittest.TestCase):
    def test_android_release_dependency_locks(self):
        def modules(filename):
            return {
                line.split("=")[0]
                for line in (ROOT / "tools/admob" / filename).read_text().splitlines()
                if line.count(":") == 2
            }

        store = modules("gradle.lockfile")
        closed = modules("production.lockfile")
        self.assertTrue(
            {
                "com.google.guava:guava:33.8.0-android",
                "com.google.protobuf:protobuf-javalite:3.25.9",
                "com.squareup.okio:okio:3.4.0",
                "com.squareup.okio:okio-jvm:3.4.0",
                "com.android.billingclient:billing:9.1.0",
            }.issubset(store)
        )
        self.assertTrue(closed)
        self.assertFalse(
            any(
                s.startswith(
                    (
                        "com.google.android.ump:",
                        "com.google.android.libraries.ads.mobile.sdk:",
                    )
                )
                for s in closed
            )
        )

        self.assertIn("com.android.billingclient:billing:9.1.0", closed)

    def test_checkout_gate_has_separate_tester_and_publisher_approval(self):
        with patch.dict(os.environ, {}, clear=True):
            for audience in ("license", "production"):
                with (
                    self.subTest(audience=audience),
                    self.assertRaisesRegex(ValueError, "confirmation"),
                ):
                    GATE.checkout_key(audience)
            os.environ["VOLLEYWAKE_PLAY_LICENSE_TESTER_CONFIRMED"] = "1"
            with self.assertRaisesRegex(ValueError, "public key"):
                GATE.checkout_key("license")
            with self.assertRaisesRegex(ValueError, "confirmation"):
                GATE.checkout_key("production")

    def test_play_public_key_shape(self):
        from cryptography.hazmat.primitives import serialization
        from cryptography.hazmat.primitives.asymmetric import ec, rsa

        with patch.dict(os.environ, {"VOLLEYWAKE_PLAY_LICENSE_TESTER_CONFIRMED": "1"}):
            for key, valid in (
                (rsa.generate_private_key(public_exponent=65537, key_size=2048), True),
                (ec.generate_private_key(ec.SECP256R1()), False),
            ):
                data = key.public_key().public_bytes(
                    serialization.Encoding.DER,
                    serialization.PublicFormat.SubjectPublicKeyInfo,
                )
                os.environ["VOLLEYWAKE_PLAY_PUBLIC_KEY"] = base64.b64encode(
                    data
                ).decode()
                if valid:
                    self.assertEqual(
                        GATE.checkout_key("license"),
                        os.environ["VOLLEYWAKE_PLAY_PUBLIC_KEY"],
                    )
                else:
                    with self.assertRaises(ValueError):
                        GATE.checkout_key("license")

    def test_native_play_signature(self):
        with tempfile.TemporaryDirectory() as dest:
            subprocess.run(
                [
                    "javac",
                    "-d",
                    dest,
                    ROOT / "tools/billing/native/PlayReceipt.java",
                    ROOT / "tests/android/PlayReceiptCheck.java",
                ],
                check=True,
            )
            subprocess.run(
                ["java", "-cp", dest, "com.gerigonder.billing.PlayReceiptCheck"],
                check=True,
            )

    def test_native_offer_uses_selected_price_currency_and_buy_option(self):
        with tempfile.TemporaryDirectory() as output:
            subprocess.run(
                [
                    "javac",
                    "-d",
                    output,
                    str(ROOT / "tools/billing/native/OfferQuote.java"),
                    str(ROOT / "tests/android/OfferQuoteCheck.java"),
                ],
                check=True,
            )
            subprocess.run(
                ["java", "-cp", output, "com.gerigonder.billing.OfferQuoteCheck"],
                check=True,
            )

    def test_preset_isolation(self):
        config = configparser.ConfigParser(interpolation=None, strict=True)
        config.read(ROOT / "export_presets.cfg", encoding="utf8")
        for name in config:
            if not name.startswith("preset.") or name.endswith(".options"):
                continue
            preset = config[name]
            features = set(preset["custom_features"].strip('"').split(","))
            include = preset["include_filter"]
            exclude = preset["exclude_filter"]
            self.assertIn("resources/store/products.json", include)
            self.assertNotIn("resources/store/*.cfg", include)
            for directory in ("backend", "tools", "tests", "marketing"):
                self.assertIn(directory + "/", exclude)
            self.assertEqual(
                "billing_license" in features,
                preset["name"] == '"Android License Test"',
            )
            if "Windows" in preset["name"] or preset["name"] == '"Android"':
                self.assertNotIn("billing_test", features)

    def test_real_export_asset_check_detects_catalog_drift(self):
        with io.BytesIO() as data, zipfile.ZipFile(data, "w") as archive:
            path = "assets/resources/store/"
            archive.writestr(
                path + "products.json",
                (ROOT / "resources/store/products.json").read_bytes(),
            )
            INSPECT.check_store_assets(archive, "")
        with io.BytesIO() as data, zipfile.ZipFile(data, "w") as archive:
            archive.writestr("base/assets/resources/store/products.json", b"{}")
            with self.assertRaises(AssertionError):
                INSPECT.check_store_assets(archive, "base/")


if __name__ == "__main__":
    unittest.main()
