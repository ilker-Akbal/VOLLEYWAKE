"""Publisher signing input checks that do not require Apple account material."""

import base64
import json
import os
import plistlib
import subprocess
import sys
import tempfile
import unittest
from datetime import datetime, timedelta, timezone
from pathlib import Path
from unittest.mock import patch

IOS = Path(__file__).resolve().parents[1] / "tools/ios"
sys.path.insert(0, str(IOS / "ci"))
import testflight


class TestFlightInputs(unittest.TestCase):
    def setUp(self):
        self.config = json.loads((IOS / "publisher.example.json").read_text())
        self.config.update(bundle_id="app.fixture.volley", enable_ads=False, enable_billing=True,
                           privacy_url="https://release-fixture.dev/privacy", support_email="qa@release-fixture.dev")
        self.team = "F" * 10
        self.cfg = testflight.config_for(json.dumps(self.config), self.team, "14")
        self.profile = {
            "TeamIdentifier": [self.team], "ApplicationIdentifierPrefix": ["LEGACYTEST"],
            "Entitlements": {"com.apple.developer.team-identifier": self.team, "get-task-allow": False,
                             "beta-reports-active": True, "application-identifier": "LEGACYTEST.app.fixture.volley"},
            "DeveloperCertificates": [b"fixture"], "UUID": "12345678-0000-0000-0000-123456789abc",
            "ExpirationDate": datetime.now(timezone.utc) + timedelta(days=2),
        }

    def test_build_number_and_unsigned_team(self):
        for n in ("0", "12", "13", "014", "10000", "13.0", "13\n"):
            with self.subTest(n=n), self.assertRaises(ValueError):
                testflight.config_for(json.dumps(self.config), self.team, n)
        self.assertEqual(14, self.cfg["build_number"])
        self.assertEqual(self.team, self.cfg["team_id"])

    def test_signed_app_needs_apple_login_in_both_profile_and_signature(self):
        entitlement = "com.apple.developer.applesignin"
        with patch.dict(os.environ, {"IOS_FIREBASE_CONFIG_B64": "fixture"}):
            with self.assertRaisesRegex(ValueError, "profile must authorize"):
                testflight.profile_id(self.profile, self.cfg)
            self.profile["Entitlements"][entitlement] = ["Default"]
            identifier = testflight.profile_id(self.profile, self.cfg)
            self.profile["ExpirationDate"] = self.profile["ExpirationDate"].replace(tzinfo=None)
            with tempfile.TemporaryDirectory() as tmp:
                app = Path(tmp)
                info = {"CFBundleIdentifier": self.cfg["bundle_id"], "CFBundleShortVersionString": "1.0.0",
                        "CFBundleVersion": str(self.cfg["build_number"])}
                (app / "Info.plist").write_bytes(plistlib.dumps(info))
                for change in ({entitlement: []}, {"application-identifier": "other"},
                               {"com.apple.developer.team-identifier": "other"}):
                    signed = {**self.profile["Entitlements"], **change}
                    with self.subTest(change=change), patch.object(testflight, "call", side_effect=[
                            plistlib.dumps(self.profile), plistlib.dumps(signed)]) as invoke:
                        with self.assertRaisesRegex(ValueError, "signature must grant"):
                            testflight.verify_signed_app(app, self.cfg, identifier, "", app, "Archive")
                        invoke.assert_called_with("Read Archive signed entitlements",
                                                  ["codesign", "--display", "--entitlements", "-", "--xml", app],
                                                  private=True)

    def test_spark_manifest_declares_identity_and_career_backup(self):
        from build import account_data_types
        self.assertEqual(set(account_data_types(False)), {"UserID", "EmailAddress", "GameplayContent"})
        self.assertEqual(set(account_data_types(True)), {"UserID", "EmailAddress", "GameplayContent", "PurchaseHistory"})

    def test_services_override_cannot_change_the_signing_identity(self):
        services = {key:self.config[key] for key in
                    ("enable_ads", "enable_billing", "uses_tracking", "tracking_domains", "privacy_url", "support_email", "admob")}
        services.update(enable_billing=False, cloud_transactions=False)
        with patch.dict(os.environ, {"IOS_RELEASE_SERVICES_JSON": json.dumps(services)}):
            cfg = testflight.config_for(json.dumps(self.config), self.team, "14")
            self.assertEqual((cfg["bundle_id"], cfg["team_id"]), (self.config["bundle_id"], self.team))
            self.assertFalse(cfg["enable_billing"])
        for change in ({"team_id":"unexpected"}, {"enable_billing":True}):
            with patch.dict(os.environ, {"IOS_RELEASE_SERVICES_JSON": json.dumps({**services, **change})}):
                with self.assertRaises(ValueError):
                    testflight.config_for(json.dumps(self.config), self.team, "14")

    def test_review_candidate_checks_the_service_and_keeps_sandbox_builds_restricted(self):
        services = {key: self.config[key] for key in
                    ("enable_ads", "enable_billing", "uses_tracking", "tracking_domains", "privacy_url", "support_email", "admob")}
        services.update(enable_billing=True, cloud_transactions=True, sandbox_checkout_only=True)
        args = json.dumps(self.config), self.team, "19"
        with patch.dict(os.environ, {"IOS_RELEASE_SERVICES_JSON": json.dumps(services)}):
            self.assertTrue(testflight.config_for(*args)["sandbox_checkout_only"])
            self.assertFalse(testflight.config_for(*args, app_store_candidate=True)["sandbox_checkout_only"])
        services.update(enable_billing=False, cloud_transactions=False)
        with patch.dict(os.environ, {"IOS_RELEASE_SERVICES_JSON": json.dumps(services)}):
            with self.assertRaisesRegex(ValueError, "candidate requires"):
                testflight.config_for(*args, app_store_candidate=True)

    def test_distribution_profile(self):
        self.assertEqual(self.profile["UUID"].upper(), testflight.profile_id(self.profile, self.cfg))
        for update in ({"TeamIdentifier": ["OTHER"]}, {"ProvisionedDevices": []},
                       {"ProvisionsAllDevices": True}, {"DeveloperCertificates": []},
                       {"ExpirationDate": datetime.now(timezone.utc) - timedelta(seconds=10)}):
            with self.subTest(update=update), self.assertRaises(ValueError):
                testflight.profile_id(dict(self.profile, **update), self.cfg)
        for update in ({"get-task-allow": True}, {"application-identifier": "LEGACYTEST.*"},
                       {"beta-reports-active": False}, {"com.apple.developer.team-identifier": "OTHER"}):
            profile = dict(self.profile, Entitlements=dict(self.profile["Entitlements"], **update))
            with self.subTest(update=update), self.assertRaises(ValueError):
                testflight.profile_id(profile, self.cfg)

    def test_profile_lookup_uses_the_name_from_cms(self):
        name = "VOLLEYWAKE App Store Profiles"
        self.assertEqual(testflight.profile_name(dict(self.profile, Name=name)), name)
        for value in (None, "", "invalid\nname"):
            with self.subTest(value=value), self.assertRaises(ValueError):
                testflight.profile_name(dict(self.profile, Name=value))

    def test_profile_setup_preserves_an_existing_copy(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)
            directories = [home / path for path in testflight.PROFILE_DIRECTORIES]
            work = home / "work"
            work.mkdir()
            identifier = testflight.profile_id(self.profile, self.cfg)
            filename = identifier + ".mobileprovision"
            original = directories[0] / filename
            original.parent.mkdir(parents=True)
            original.write_bytes(b"fixture")
            with patch("builtins.print"):
                testflight.install_profile(b"fixture", identifier, directories, {}, work / "restore.json")
            installed = directories[1] / filename
            self.assertEqual(installed.read_bytes(), original.read_bytes())
            testflight.cleanup(work)
            self.assertTrue(original.exists())
            self.assertFalse(installed.exists())

    def test_binary_input_and_private_child_errors(self):
        data = bytes(range(150))
        self.assertEqual(testflight.decode(base64.encodebytes(data).decode(), "FIXTURE"), data)
        for value in ("", "==="):
            with self.assertRaises(ValueError):
                testflight.decode(value, "FIXTURE")
        with self.assertRaises(RuntimeError) as failure:
            testflight.call("Fixture", [sys.executable, "-c", "raise SystemExit(2)", "private-argument"], private=True)
        self.assertNotIn("private-argument", str(failure.exception))

    def test_upload_logs_keep_only_validation_codes(self):
        run = subprocess.CompletedProcess([], 1, stdout=b"ITMS-90000 response=private-result")
        with patch.object(testflight.subprocess, "run", return_value=run):
            with self.assertRaisesRegex(RuntimeError, "ITMS-90000") as failure:
                testflight.deliver(Path("app.ipa"), Path("private_keys"), "fixture", "fixture")
        self.assertNotIn("private-result", str(failure.exception))

    def test_cleanup_discards_private_files_if_keychain_restore_fails(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            work = root / "work"
            work.mkdir()
            (work / "temporary.keychain-db").touch()
            (work / "identity.p12").touch()
            (work / "restore.json").write_text(json.dumps({"keychains": ["original"]}))
            with patch.object(testflight, "call", side_effect=[RuntimeError("restore failed"), None]) as command:
                with self.assertRaisesRegex(RuntimeError, "restore failed"):
                    testflight.cleanup(work)
            self.assertEqual(command.call_count, 2)
            self.assertFalse(work.exists())
