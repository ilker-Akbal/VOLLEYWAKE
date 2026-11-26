"""Decode picture and sound, inspect real event evidence and generate viewing thumbnails."""

import hashlib
import json
import math
import subprocess
from collections import Counter
from fractions import Fraction
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from media_tools import ROOT, BUILD, ensure
from video import TITLES, D

M = ROOT / "marketing"
NEEDED = {
    "their-ammo": {"fire", "catch"},
    "perfect-catch": {"perfect_catch"},
    "perfect-return": {"perfect_return"},
    "chain-reaction": {"reaction"},
    "power-combo": {"fusion_fire", "echo_fire", "split"},
    "boss-counter": {"perfect_return", "boss_phase"},
}


def invoke(exe, *params):
    return subprocess.check_output(
        [str(v) for v in [exe, "-v", "error", *params]], timeout=150
    )


def inspect(video, w, h, length):
    data = json.loads(
        invoke(PROBE, "-show_streams", "-show_format", "-of", "json", video)
    )
    (vision,) = [s for s in data["streams"] if s["codec_type"] == "video"]
    (mix,) = [s for s in data["streams"] if s["codec_type"] == "audio"]
    rate = Fraction(vision["avg_frame_rate"])
    assert (
        vision["codec_name"],
        vision["width"],
        vision["height"],
        vision["pix_fmt"],
    ) == ("h264", w, h, "yuv420p"), video
    assert rate in (30, 60) and abs(float(vision["duration"]) - length) < 1 / float(
        rate
    ), video
    assert (
        mix["codec_name"] == "aac"
        and mix["channels"] == 2
        and int(mix["sample_rate"]) == 48000
        and abs(float(mix["duration"]) - length) < 0.08
    ), video
    # Decode every source frame. Small sampled arrays detect blank or frozen material.
    frames = np.frombuffer(
        invoke(
            FF,
            "-i",
            video,
            "-vf",
            "fps=2,scale=48:80",
            "-an",
            "-pix_fmt",
            "gray",
            "-f",
            "rawvideo",
            "pipe:1",
        ),
        dtype=np.uint8,
    ).reshape((-1, 80, 48))
    sounds = (
        np.frombuffer(
            invoke(
                FF,
                "-i",
                video,
                "-map",
                "0:a:0",
                "-ac",
                "1",
                "-ar",
                "8000",
                "-f",
                "s16le",
                "pipe:1",
            ),
            dtype="<i2",
        ).astype("float64")
        / 32768
    )
    samples = [hashlib.sha256(a.tobytes()).digest() for a in frames]
    assert (
        len(set(samples[:6])) >= 4
        and len(set(samples)) >= len(samples) * 0.60
        and frames.max() - frames.min() > 100
    ), video
    rms = math.sqrt(float(np.mean(sounds**2)))
    peak = float(np.abs(sounds).max())
    assert 0.0004 < rms < 0.9 and peak < 1 and len(sounds) > 7900 * (length - 0.1), (
        video
    )
    return {
        "file": video.relative_to(M).as_posix(),
        "size": [w, h],
        "fps": float(rate),
        "frames": int(vision["nb_frames"]),
        "seconds": float(vision["duration"]),
        "video": "H.264 yuv420p",
        "audio": "AAC stereo 48000 Hz",
        "rms_dbfs": round(20 * math.log10(rms), 2),
        "peak_dbfs": round(20 * math.log10(peak), 2),
        "unique_sampled_frames": len(set(samples)),
        "sampled_frames": len(samples),
        "sha256": hashlib.sha256(video.read_bytes()).hexdigest(),
    }


def main():
    (BUILD / "qa").mkdir(parents=True, exist_ok=True)
    event_log = {}
    rows = []
    for lang in ("en", "tr"):
        for i, name in enumerate(TITLES):
            take = json.loads(
                (
                    BUILD
                    / ("camera" if lang == "en" else "camera-tr")
                    / (name + ".json")
                ).read_text()
            )
            assert (
                take["capture_only"]
                and take["profile_storage"] == ""
                and take["image_frames"] == 240
                and take["viewport"] == [1080, 1920]
            )
            events = take["events"]
            counts = Counter(e["event"] for e in events)
            assert (
                NEEDED[name] <= counts.keys()
                and 0 < events[0]["tick"] - int(take["recipe"]["start"]) <= 180
            ), (name, counts)
            event_log[f"{lang}/{name}"] = {
                "seed": take["recipe"]["seed"],
                "mode": take["recipe"]["mode"],
                "start_tick": take["recipe"]["start"],
                "end_tick": take["tick"],
                "picks": take["picks"],
                "first_event_seconds": round(
                    (events[0]["tick"] - take["recipe"]["start"]) / 60, 3
                ),
                "events": events,
                "counts": counts,
                "profile_storage": "memory",
                "size": take["viewport"],
            }
            thumb = M / "preview/posters" / lang / (name + ".jpg")
            thumb.parent.mkdir(parents=True, exist_ok=True)
            invoke(
                FF,
                "-y",
                "-ss",
                "0.85",
                "-i",
                M / "social" / lang / (name + ".mp4"),
                "-frames:v",
                "1",
                "-vf",
                "scale=360:640",
                "-q:v",
                "3",
                thumb,
            )
        for variant in [lang, "clean" if lang == "en" else "clean-tr"]:
            for name in TITLES:
                rows.append(
                    inspect(M / "social" / variant / (name + ".mp4"), 1080, 1920, 8)
                )
            rows.append(
                inspect(
                    M / "trailers" / variant / "gameplay-trailer.mp4", 1080, 1920, 27
                )
            )
        rows.append(inspect(M / "website/media" / lang / "trailer.mp4", 720, 1280, 27))
        play = M / "store/google/preview" / (lang + ".mp4")
        original = (
            M
            / "trailers"
            / ("clean" if lang == "en" else "clean-tr")
            / "gameplay-trailer.mp4"
        )
        assert (
            hashlib.sha256(play.read_bytes()).digest()
            == hashlib.sha256(original.read_bytes()).digest()
        )
    # The pilot must produce the same event sequence in both presentation languages.
    for name in TITLES:
        assert event_log["en/" + name]["events"] == event_log["tr/" + name]["events"], (
            name
        )
    out = ROOT / "docs/media/phase7"
    out.mkdir(parents=True, exist_ok=True)
    (out / "video-checks.json").write_text(
        json.dumps(
            {
                "social": 24,
                "trailers": 4,
                "web": 2,
                "play_preview_copies": 2,
                "files": rows,
            },
            indent=2,
        )
        + "\n",
        encoding="utf8",
    )
    (out / "capture-events.json").write_text(
        json.dumps(event_log, ensure_ascii=False, indent=2) + "\n", encoding="utf8"
    )
    thumbsheet = Image.new("RGB", (900, 590), "#101e29")
    draw = ImageDraw.Draw(thumbsheet)
    font = ImageFont.truetype(str(D), 24)
    for index, name in enumerate(TITLES):
        shot = Image.open(M / "preview/posters/en" / (name + ".jpg")).resize((149, 265))
        x = (index % 6) * 150
        thumbsheet.paste(shot, (x, 0))
        second = BUILD / "qa" / f"{name}-late.jpg"
        invoke(
            FF,
            "-y",
            "-ss",
            "5.4",
            "-i",
            M / "social/en" / (name + ".mp4"),
            "-frames:v",
            "1",
            "-vf",
            "scale=149:265",
            second,
        )
        thumbsheet.paste(Image.open(second), (x, 285))
        draw.text((x + 2, 551), name.replace("-", " "), font=font, fill="#f5f2e8")
    thumbsheet.save(out / "shorts.jpg", quality=91)
    print(
        f"{len(rows)} distinct MP4s decoded, 2 matching store copies, 12 verified seed/event records."
    )


if __name__ == "__main__":
    FF, PROBE = ensure()
    main()
