"""Exercise native-shaped StoreKit events with all OS profile paths redirected to a temp area."""

import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


class AppleWalletFixture(unittest.TestCase):
    def test_native_callback_wallet_isolation(self):
        self.run_wallet_fixture("apple_wallets")

    def test_interrupted_store_delivery(self):
        self.run_wallet_fixture("apple_delivery")

    def run_wallet_fixture(self, script):
        root = Path(__file__).resolve().parents[1]
        engine = os.getenv("VOLLEYWAKE_GODOT") or shutil.which("godot")
        if not engine and os.name == "nt":
            engine = r"C:\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe"
        if not engine or not Path(engine).is_file():
            self.skipTest("Godot release engine unavailable")
        if sys.platform == "darwin":
            self.skipTest(
                "This isolated filesystem regression runs on Windows or Linux"
            )
        with tempfile.TemporaryDirectory(prefix="volley-wallets-") as folder:
            env = dict(
                os.environ,
                APPDATA=folder,
                XDG_DATA_HOME=folder,
                VOLLEY_WALLET_TEST_ROOT=folder,
            )
            result = subprocess.run(
                [
                    engine,
                    "--headless",
                    "--path",
                    str(root),
                    "--script",
                    f"res://tests/{script}.gd",
                ],
                env=env,
                capture_output=True,
                text=True,
                errors="replace",
                timeout=60,
            )
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertIn("failed=0", result.stdout)
