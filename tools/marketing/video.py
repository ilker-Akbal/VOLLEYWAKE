"""Encode continuous station footage and the localized public trailers."""

import argparse
import hashlib
import json
import shutil
import subprocess
import tempfile
from pathlib import Path

from media_tools import ROOT, ensure
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

CAPTURE = ROOT / "build/phase-10/0.10.1/qa/capture"
DELIVERY = ROOT / "build/phase-10/0.10.1/media"
WEB = ROOT / "marketing/website/media"
MUSIC = ROOT / "assets/audio/orbit.wav"
DISPLAY = ROOT / "assets/fonts/BarlowCondensed-Bold.ttf"
FPS = 30
SIZE = (540, 960)
OUTRO = 1.8
SCREEN_COLOR = "scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p"


def frames(directory):
    """Reject gaps, duplicates with other padding, and mismatched ordinals."""
    rows = sorted(directory.glob("*.jpg"))
    if not rows or [row.name for row in rows] != [
        f"{i:04}.jpg" for i in range(len(rows))
    ]:
        raise ValueError(
            f"Expected contiguous JPEGs beginning at 0000.jpg in {directory}"
        )
    return rows


def run(*args):
    return subprocess.run(
        [str(p) for p in args], check=True, capture_output=True, timeout=300
    )


def hash_sequence(rows):
    digest = hashlib.sha256()
    for row in rows:
        digest.update(row.name.encode("ascii"))
        digest.update(hashlib.sha256(row.read_bytes()).digest())
    return digest.hexdigest()


def end_card(native, lang, target):
    source = native.filter(ImageFilter.GaussianBlur(13))
    canvas = ImageEnhance.Brightness(source).enhance(0.28).convert("RGB")
    canvas = Image.blend(canvas, Image.new("RGB", SIZE, "#091721"), 0.45)
    draw = ImageDraw.Draw(canvas)
    draw.line((50, 438, 131, 438), fill="#83efd1", width=4)
    draw.text(
        (47, 450),
        "VOLLEYWAKE",
        font=ImageFont.truetype(str(DISPLAY), 88),
        fill="#eff9f2",
        anchor="lt",
    )
    slogan = "BUILD. DEFEND. DOMINATE." if lang == "en" else "GELİŞTİR. SAVUN. HÜKMET."
    draw.text(
        (51, 555),
        slogan,
        font=ImageFont.truetype(str(DISPLAY), 35),
        fill="#86edd1",
        anchor="lt",
    )
    canvas.save(target)


def inspect(probe, ffmpeg, video, expected_frames, expect_audio):
    data = json.loads(
        run(
            probe,
            "-v",
            "error",
            "-count_frames",
            "-show_streams",
            "-show_format",
            "-of",
            "json",
            video,
        ).stdout
    )
    (visual,) = [s for s in data["streams"] if s["codec_type"] == "video"]
    audio = [s for s in data["streams"] if s["codec_type"] == "audio"]
    assert visual["codec_name"] == "h264" and visual["pix_fmt"] == "yuv420p"
    assert (visual["width"], visual["height"]) == SIZE and visual[
        "avg_frame_rate"
    ] == "30/1"
    assert int(visual["nb_read_frames"]) == expected_frames
    assert bool(audio) == expect_audio
    if expect_audio:
        assert audio[0]["codec_name"] == "aac" and audio[0]["sample_rate"] == "48000"
    run(ffmpeg, "-v", "error", "-xerror", "-i", video, "-f", "null", "-")
    return {
        "frames": expected_frames,
        "size": list(SIZE),
        "fps": FPS,
        "duration_seconds": float(visual["duration"]),
        "audio": "AAC" if expect_audio else None,
        "sha256": hashlib.sha256(video.read_bytes()).hexdigest(),
    }


def encode_lang(lang, capture, delivery, ffmpeg, probe):
    source = capture / "frames" / lang
    rows = frames(source)
    if len(rows) < 180:
        raise ValueError(
            "The promotional take must supply at least six seconds of live frames"
        )
    samples = [rows[0], rows[len(rows) // 3], rows[len(rows) * 2 // 3], rows[-1]]
    if len({p.read_bytes() for p in samples}) < 3:
        raise ValueError(f"Static gameplay take at {source}")
    for path in samples:
        with Image.open(path) as im:
            if im.format != "JPEG" or im.size != SIZE:
                raise ValueError(f"Unexpected engine frame at {path}")
    stream = ["-framerate", str(FPS), "-start_number", "0", "-i", source / "%04d.jpg"]
    codec = [
        "-c:v",
        "libx264",
        "-preset",
        "fast",
        "-crf",
        "18",
        "-threads",
        "3",
        "-pix_fmt",
        "yuv420p",
        "-color_range",
        "tv",
        "-colorspace",
        "bt709",
        "-color_primaries",
        "bt709",
        "-color_trc",
        "bt709",
        "-movflags",
        "+faststart",
    ]
    base = [ffmpeg, "-hide_banner", "-loglevel", "error", "-y"]
    delivery.mkdir(parents=True, exist_ok=True)
    web = WEB / lang
    web.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=delivery) as folder:
        work = Path(folder)
        clean = work / "gameplay.mp4"
        run(*base, *stream, "-map", "0:v", "-an", "-vf", SCREEN_COLOR, *codec, clean)
        clean_report = inspect(probe, ffmpeg, clean, len(rows), False)
        done = delivery / f"VOLLEYWAKE-gameplay-{lang}.mp4"
        clean.replace(done)
        with Image.open(rows[len(rows) // 3]) as image:
            image.convert("RGB").save(web / "poster.webp", quality=90, method=5)
        with Image.open(rows[-1]) as image:
            end_card(image.convert("RGB"), lang, work / "end.png")
        title_frames = round(OUTRO * FPS)
        total_frames = len(rows) + title_frames
        duration = total_frames / FPS
        # Encode the full native take before the title. Both source and title have the same SAR and time base.
        graph = (
            f"[0:v]{SCREEN_COLOR},setsar=1,setpts=PTS-STARTPTS[g];"
            f"[1:v]trim=end_frame={title_frames},{SCREEN_COLOR},setsar=1,setpts=PTS-STARTPTS[e];"
            "[g][e]concat=n=2:v=1:a=0[v];"
            f"[2:a]volume=0.8,atrim=duration={duration},afade=t=in:st=0:d=0.2,"
            f"afade=t=out:st={duration - 0.8}:d=0.8[a]"
        )
        rendered = work / "trailer.mp4"
        run(
            *base,
            *stream,
            "-loop",
            "1",
            "-framerate",
            str(FPS),
            "-i",
            work / "end.png",
            "-stream_loop",
            "-1",
            "-i",
            MUSIC,
            "-filter_complex",
            graph,
            "-map",
            "[v]",
            "-map",
            "[a]",
            "-c:a",
            "aac",
            "-ar",
            "48000",
            "-ac",
            "2",
            "-b:a",
            "128k",
            *codec,
            rendered,
        )
        report = inspect(probe, ffmpeg, rendered, total_frames, True)
        shutil.copyfile(rendered, delivery / f"VOLLEYWAKE-trailer-{lang}.mp4")
        rendered.replace(web / "trailer.mp4")
    return {
        "language": lang,
        "capture": f"frames/{lang}/%04d.jpg",
        "capture_frames": len(rows),
        "frame_sequence_sha256": hash_sequence(rows),
        "clean_gameplay": clean_report,
        "trailer": report,
        "title_frames": title_frames,
        "music": "assets/audio/orbit.wav",
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--capture", type=Path, default=CAPTURE)
    args = parser.parse_args()
    ffmpeg, probe = ensure()
    result = [
        encode_lang(lang, args.capture, DELIVERY, ffmpeg, probe)
        for lang in ("en", "tr")
    ]
    path = ROOT / "marketing/trailers/sources.json"
    path.write_text(
        json.dumps({"version": "0.10.1", "takes": result}, indent=2) + "\n",
        encoding="utf-8",
    )
    for row in result:
        print(
            row["language"],
            row["capture_frames"],
            "gameplay frames;",
            row["trailer"]["duration_seconds"],
            "s trailer",
        )


if __name__ == "__main__":
    main()
