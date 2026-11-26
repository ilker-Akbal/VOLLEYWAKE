"""Integration checks for the isolated movie maker at both supported frame rates."""

import json
import subprocess
import sys
import unittest
from media_tools import BUILD, ROOT, ensure

DRIVER = ROOT / "tools/marketing/capture.py"


class CameraTests(unittest.TestCase):
    def run_capture(self, *args):
        return subprocess.run(
            [sys.executable, "-B", DRIVER, *args],
            cwd=ROOT,
            capture_output=True,
            timeout=180,
        )

    def test_two_frame_rates_have_identical_real_events(self):
        proof = {}
        _, probe = ensure()
        for rate in (30, 60):
            result = self.run_capture(
                "movies",
                "--shot",
                "boss-counter",
                "--seconds",
                "2",
                "--fps",
                str(rate),
                "--output",
                f"qa/rate-{rate}",
            )
            self.assertEqual(
                result.returncode, 0, result.stderr.decode(errors="replace")
            )
            base = BUILD / f"qa/rate-{rate}/camera/boss-counter"
            info = json.loads(base.with_suffix(".json").read_text())
            meta = json.loads(
                subprocess.check_output(
                    [
                        str(probe),
                        "-v",
                        "error",
                        "-f",
                        "mjpeg",
                        "-framerate",
                        str(rate),
                        "-count_frames",
                        "-show_streams",
                        "-of",
                        "json",
                        str(base.with_suffix(".mjpg")),
                    ]
                )
            )["streams"][0]
            self.assertEqual(
                (int(meta["nb_read_frames"]), meta["width"], meta["height"]),
                (rate * 2, 1080, 1920),
            )
            self.assertTrue(info["capture_only"])
            self.assertEqual(info["profile_storage"], "")
            self.assertEqual(info["frames"], info["image_frames"])
            self.assertIn("perfect_return", [e["event"] for e in info["events"]])
            proof[str(rate)] = {
                "frames": info["frames"],
                "size": info["viewport"],
                "end_tick": info["tick"],
                "events": info["events"],
            }
        self.assertEqual(proof["30"]["events"], proof["60"]["events"])
        self.assertEqual(proof["30"]["end_tick"], proof["60"]["end_tick"])
        path = ROOT / "docs/media/phase7/capture-rates.json"
        path.parent.mkdir(exist_ok=True, parents=True)
        path.write_text(json.dumps(proof, indent=2) + "\n", encoding="utf8")

    def test_unknown_catalog_item_rejected(self):
        result = self.run_capture(
            "scan",
            "--shot",
            "boss-counter",
            "--powers",
            "nonexistent-upgrade",
            "--output",
            "qa/invalid",
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse((BUILD / "qa/invalid/scan/boss-counter.json").exists())

    def test_output_stays_inside_phase_directory(self):
        result = self.run_capture("stills", "--output", "../../outside")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(b"below build/phase-7", result.stderr)


if __name__ == "__main__":
    unittest.main()
