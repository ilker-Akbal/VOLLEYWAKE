"""License gates, locked Android dependencies and release asset isolation."""

import configparser
import importlib.util
import io
import json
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
                        "com.android.billingclient:",
                        "com.google.android.ump:",
                        "com.google.android.libraries.ads.mobile.sdk:",
                    )
                )
                for s in closed
            )
        )

    def test_tester_attestation_and_public_service_required(self):
        for confirmed, expected in (("", "confirmed"), ("1", "HTTPS")):
            with (
                self.subTest(confirmed=confirmed),
                patch.dict(
                    os.environ, {"VOLLEYWAKE_PLAY_LICENSE_TESTER_CONFIRMED": confirmed}
                ),
                self.assertRaisesRegex(ValueError, expected),
            ):
                GATE.check_license_config(ROOT)

    def test_rejects_untrusted_origin_or_missing_key(self):
        with (
            tempfile.TemporaryDirectory() as d,
            patch.dict(os.environ, {"VOLLEYWAKE_PLAY_LICENSE_TESTER_CONFIRMED": "1"}),
        ):
            root = Path(d)
            folder = root / "resources/store"
            folder.mkdir(parents=True)
            for origin in (
                "http://shop.invalid",
                "https://127.0.0.1",
                "https://localhost",
                "https://host.invalid",
                "https://not-public",
                "https://demo.example.org",
                "https://someone@shop.invalid",
                "https://www.google.com/a",
                "https://www.google.com",
            ):
                with self.subTest(origin=origin):
                    (folder / "service.cfg").write_text(
                        "[verifier]\norigin=" + json.dumps(origin) + '\npublic_key=""\n'
                    )
                    with self.assertRaises(ValueError):
                        GATE.check_license_config(root)

    def test_valid_public_rsa_verifier(self):
        from cryptography.hazmat.primitives import serialization
        from cryptography.hazmat.primitives.asymmetric import rsa

        key = rsa.generate_private_key(
            public_exponent=65537, key_size=2048
        ).public_key()
        pem = key.public_bytes(
            serialization.Encoding.PEM, serialization.PublicFormat.SubjectPublicKeyInfo
        ).decode("ascii")
        with (
            tempfile.TemporaryDirectory() as d,
            patch.dict(os.environ, {"VOLLEYWAKE_PLAY_LICENSE_TESTER_CONFIRMED": "1"}),
        ):
            root = Path(d)
            folder = root / "resources/store"
            folder.mkdir(parents=True)
            (folder / "service.cfg").write_text(
                '[verifier]\nrealm="license"\norigin="https://store.android.com"\npublic_key='
                + json.dumps(pem)
            )
            GATE.check_license_config(root)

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
            self.assertIn("resources/store/*.cfg", include)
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
            archive.writestr(
                path + "service.cfg", b'[verifier]\norigin=""\npublic_key=""\n'
            )
            INSPECT.check_store_assets(archive, "")
        with io.BytesIO() as data, zipfile.ZipFile(data, "w") as archive:
            archive.writestr("base/assets/resources/store/products.json", b"{}")
            with self.assertRaises(AssertionError):
                INSPECT.check_store_assets(archive, "base/")


if __name__ == "__main__":
    unittest.main()
