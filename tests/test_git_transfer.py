"""Transfer audit regression scenarios. Temporary Git objects contain synthetic placeholders."""

import os
import subprocess
import tempfile
import unittest
import zipfile
from pathlib import Path

from tools.audit_git import excluded, run


class GitTransfer(unittest.TestCase):
    def test_filtered_paths_and_canonical_trailer(self):
        for name in (
            "build/a.apk",
            "profile.json.bak",
            "marketing/social/clean/catch.mp4",
            ".env.qa",
            "private/upload.keystore",
            "android-sdk/platform-tools/adb",
            "files/qa-session-1.csv",
        ):
            self.assertTrue(excluded(name), name)
        for name in (
            "marketing/website/media/en/trailer.mp4",
            "tools/admob/native/ConsentGate.java",
            "scripts/services/profile_store.gd",
        ):
            self.assertFalse(excluded(name), name)

    def test_deleted_archive_and_credential_are_still_in_history(self):
        with tempfile.TemporaryDirectory() as work:
            previous = Path.cwd()
            try:
                os.chdir(work)

                def git(*args):
                    subprocess.run(["git", *args], capture_output=True, check=True)

                git("init", "-q")
                git("config", "user.email", "fixture@example.invalid")
                git("config", "user.name", "Transfer fixture")
                archive = Path("generated.zip")
                with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as zipped:
                    zipped.writestr("sample.txt", "ghp_" + "x" * 40)
                git("add", ".")
                git("commit", "-qm", "historical fixture")
                archive.unlink()
                Path("source.txt").write_text("source")
                git("add", "-A")
                git("commit", "-qm", "remove archive from tip")
                report = run("HEAD")
                self.assertEqual(2, report["commits"])
                self.assertEqual(["generated.zip"], report["forbidden"])
                self.assertTrue(
                    any(f["rule"] == "GitHub credential" for f in report["findings"])
                )
            finally:
                os.chdir(previous)
