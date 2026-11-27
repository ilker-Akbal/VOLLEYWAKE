"""Check published Phase 9 screenshots and decode both game trailers."""

import json
from pathlib import Path

from media_tools import ROOT, ensure
from screenshots import CAPTURE, verify
from video import DELIVERY, WEB, frames, hash_sequence, inspect


def check(capture=None):
    count = verify(capture)
    ffmpeg, probe = ensure()
    report = json.loads(
        (ROOT / "marketing/trailers/sources.json").read_text(encoding="utf-8")
    )
    assert report["version"] in {"0.9.1","0.10.0","0.10.1"} and [
        row["language"] for row in report["takes"]
    ] == ["en", "tr"]
    for row in report["takes"]:
        lang = row["language"]
        size = row["capture_frames"]
        assert (
            inspect(
                probe,
                ffmpeg,
                WEB / lang / "trailer.mp4",
                size + row["title_frames"],
                True,
            )
            == row["trailer"]
        )
        if capture:
            inputs = frames(Path(capture) / "frames" / lang)
            assert (
                len(inputs) == size
                and hash_sequence(inputs) == row["frame_sequence_sha256"]
            )
            assert (
                inspect(
                    probe,
                    ffmpeg,
                    DELIVERY / f"VOLLEYWAKE-gameplay-{lang}.mp4",
                    size,
                    False,
                )
                == row["clean_gameplay"]
            )
    print(f"MEDIA localized_screenshots={count} decoded_trailers=2")


if __name__ == "__main__":
    check(CAPTURE if CAPTURE.is_dir() else None)
