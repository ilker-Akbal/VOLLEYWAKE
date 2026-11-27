"""Phase 9 camera and publishing regression checks independent of external accounts."""

import json
import tempfile
import unittest
from pathlib import Path

from PIL import Image, ImageChops
from screenshots import CLEAN, ROOT, SHOTS, SIZE, read_frame, store_poster, verify
from video import frames


class CameraTests(unittest.TestCase):
    def test_frame_sequences_reject_a_missing_start_or_gap(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            (folder / "0001.jpg").touch()
            with self.assertRaises(ValueError):
                frames(folder)
            (folder / "0000.jpg").touch()
            self.assertEqual(len(frames(folder)), 2)
            (folder / "0003.jpg").touch()
            with self.assertRaises(ValueError):
                frames(folder)

    def test_poster_preserves_native_viewport_in_both_languages(self):
        # The actual game render must appear unmodified inside each localized poster.
        for lang in ("en", "tr"):
            frame = read_frame(CLEAN / "phone" / lang / "01.png")
            poster, (x, y, w, h) = store_poster(frame, SHOTS[0], lang)
            self.assertEqual(poster.size, SIZE)
            self.assertEqual(w * 16, h * 9)
            self.assertIsNone(
                ImageChops.difference(
                    poster.crop((x, y, x + w, y + h)),
                    frame.resize((w, h), Image.Resampling.LANCZOS),
                ).getbbox()
            )

    def test_both_localized_campaign_deliveries_have_verified_sources(self):
        self.assertEqual(verify(), 12)
        video = json.loads(
            (ROOT / "marketing/trailers/sources.json").read_text(encoding="utf-8")
        )
        self.assertEqual({take["language"] for take in video["takes"]}, {"en", "tr"})
        for take in video["takes"]:
            self.assertEqual(take["capture_frames"], take["clean_gameplay"]["frames"])
            self.assertGreaterEqual(take["capture_frames"], 180)
            self.assertEqual(
                take["clean_gameplay"]["frames"] + take["title_frames"],
                take["trailer"]["frames"],
            )


if __name__ == "__main__":
    unittest.main()
