"""Generate the original VOLLEYWAKE ordnance sheet, station plates and stereo-safe combat sounds."""

from pathlib import Path
import array
import math
import random
import wave

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets/art"
SOUND = ROOT / "assets/audio/combat"
WEAPONS = (
    "pulse",
    "gatling",
    "railgun",
    "missiles",
    "tesla",
    "plasma",
    "frost",
    "scatter",
    "beam",
    "drone_gun",
)
COLORS = (
    "46f4d8",
    "ffd37a",
    "a8baff",
    "ffab63",
    "c7a3ff",
    "fd70bd",
    "83d9ff",
    "ffe39b",
    "fff3b5",
    "8bf9aa",
)


def svg(width, height, body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">{body}</svg>\n'


def path(d, fill, edge="none", width=1):
    return f'<path d="{d}" fill="{fill}" stroke="{edge}" stroke-width="{width}" stroke-linejoin="round"/>'


def ring(x, y, radius, color, width=1, fill="none"):
    return f'<circle cx="{x}" cy="{y}" r="{radius}" fill="{fill}" stroke="{color}" stroke-width="{width}"/>'


def sheet():
    heads = [
        "M88 32 Q102 20 124 26 L138 32 122 38 Q102 44 88 32Z",
        "M58 32 L126 29 141 32 126 35Z",
        "M16 32 L110 29 120 24 146 32 120 40 110 35Z",
        "M83 24 L108 24 130 28 139 32 130 36 104 40 82 40 91 34 70 33 73 31 91 29Z",
        "M32 39 L57 26 75 36 96 20 90 30 116 25 108 33 139 29 112 40 119 32 86 40 94 28 75 44 58 33Z",
        "M92 32 Q104 9 125 19 Q145 26 132 44 Q109 58 92 32Z",
        "M68 32 L99 24 111 11 115 23 130 21 141 32 128 42 116 38 106 51 99 39Z",
        "M89 32 L104 27 112 24 133 30 140 32 120 36 110 42Z",
        "M5 31 L116 27 140 32 117 37 5 33Z",
        "M67 27 L104 26 126 22 139 28 118 34 138 36 126 42 104 36 67 36 90 32Z",
    ]
    cells = []
    for style in range(3):
        for index, (color, head) in enumerate(zip(COLORS, heads)):
            glow = ("0.35", "0.12", "0.55")[style]
            core = ("#f5ffff", "none", "#fffcee")[style]
            tail = path(
                "M4 32 Q53 29 108 23 L128 32 108 41 Q50 34 4 32Z", f"url(#t{index})"
            )
            detail = path(
                head, f"#{color}" if style != 1 else "#102637", f"#{color}", 2
            )
            if index == 3:
                detail += path(
                    "M94 27 L85 17 104 21 111 26 M94 37 L85 47 104 43 111 38",
                    "#617688",
                    "#ffddb9",
                    1,
                )
                detail += path("M86 29 L41 33 87 35 98 32Z", "#ffb46c")
            if index == 5:
                detail += '<ellipse cx="115" cy="32" rx="24" ry="11" transform="rotate(-27 115 32)" fill="none" stroke="#ffe2ff" stroke-width="2.6"/>'
                detail += ring(116, 32, 11, "#ffe5fa", 1.2, "#ffeaff")
            if index == 6:
                detail += path(
                    "M76 32 L111 28 111 15 115 29 134 32 113 34 107 46 109 35Z",
                    "#e9faff",
                )
            detail += path("M67 32 L113 30 130 32 115 34Z", core, "#f6fffe", 1)
            cells.append(
                f'<g transform="translate({index * 160} {style * 64})">{tail}<g opacity="{glow}">{path(head, "none", "#" + color, 8)}</g>{detail}</g>'
            )
    defs = "".join(
        f'<linearGradient id="t{i}"><stop stop-color="#{c}" stop-opacity="0"/><stop offset=".63" stop-color="#{c}" stop-opacity=".5"/><stop offset="1" stop-color="#{c}"/></linearGradient>'
        for i, c in enumerate(COLORS)
    )
    (ART / "ordnance.svg").write_text(
        svg(1600, 192, "<defs>" + defs + "</defs>" + "".join(cells)), encoding="utf8"
    )


def station():
    defs = '<defs><linearGradient id="metal" x2=".55" y2="1"><stop stop-color="#bed5d9"/><stop offset=".24" stop-color="#76969e"/><stop offset=".55" stop-color="#355767"/><stop offset="1" stop-color="#172c40"/></linearGradient><radialGradient id="hub"><stop stop-color="#dffff6"/><stop offset=".42" stop-color="#83eedc"/><stop offset=".75" stop-color="#31878e"/><stop offset="1" stop-color="#152e42"/></radialGradient></defs>'
    cells = []
    for i, (plate, edge, lamps) in enumerate(
        (
            ("url(#metal)", "#b2cace", "#98f9d8"),
            ("#0b2639", "#63c5ce", "#b2efff"),
            ("#50637d", "#ead5b3", "#ffce87"),
        )
    ):
        body = (
            ring(128, 128, 91, "#15202e", 10, "#0b1929")
            + ring(128, 128, 88, edge, 1)
            + ring(128, 128, 61, "#698897", 5)
        )
        for n in range(8):
            part = path(
                "M101 47 L112 27 139 27 151 45 148 59 137 67 116 66 104 59Z",
                plate,
                edge,
                2,
            )
            part += path(
                "M107 47 L116 34 136 34 144 47 137 53 115 53Z", "#243b4c", "#6b8793", 1
            )
            part += path("M111 43 L117 35 134 35 139 42 131 42 127 39 119 44Z", lamps)
            for y in (57, 61, 65):
                part += path(f"M117 {y}h19", "none", "#111e2b", 2)
            part += ring(108, 52, 2, "#aec4c1", 1, "#172c3d") + ring(
                143, 52, 2, "#aec4c1", 1, "#172c3d"
            )
            body += f'<g transform="rotate({n * 45 + 22.5} 128 128)">{part}</g>'
        body += ring(128, 128, 48, "#a9c1bd", 3, "#1e3545") + ring(
            128, 128, 39, "#537381", 4, "url(#hub)"
        )
        cells.append(f'<g transform="translate({i * 256} 0)">{body}</g>')
    barrel = path(
        "M15 36 L35 18 91 18 103 23 145 23 155 29 155 43 146 49 100 49 91 54 35 54Z",
        "url(#metal)",
        "#b4cccb",
        2,
    )
    barrel += path(
        "M26 36 L44 24 92 24 104 29 147 29 147 43 101 43 91 49 44 49Z", "#12283b"
    )
    barrel += path(
        "M37 36 L55 30 90 30 99 34 144 34 144 38 96 38 87 41 52 41Z", "#a0fff1"
    )
    for x in (48, 59, 70, 81):
        barrel += path(f"M{x} 21l-5 9 M{x} 51l-5 -8", "none", "#bdcdcb", 2)
    (ART / "station_hardware.svg").write_text(
        svg(
            768,
            328,
            defs + "".join(cells) + f'<g transform="translate(0 256)">{barrel}</g>',
        ),
        encoding="utf8",
    )


def voices():
    SOUND.mkdir(parents=True, exist_ok=True)
    # Each barrel has its own pitch contour, harmonic content, noise and decay.
    timbres = [
        (580, 170, 0.19, 0.10),
        (195, 74, 0.10, 0.66),
        (1300, 84, 0.30, 0.34),
        (176, 42, 0.34, 0.58),
        (1120, 290, 0.24, 0.36),
        (285, 57, 0.35, 0.18),
        (1540, 610, 0.28, 0.13),
        (365, 87, 0.19, 0.62),
        (540, 465, 0.16, 0.03),
        (780, 240, 0.16, 0.21),
    ]
    timbres += [
        (810, 240, 0.13, 0.42),
        (180, 48, 0.33, 0.48),
        (1170, 160, 0.28, 0.67),
        (1400, 360, 0.30, 0.17),
    ]
    for idx, (name, values) in enumerate(
        zip(
            WEAPONS + ("contact_light", "contact_heavy", "armor_crack", "weak_contact"),
            timbres,
        )
    ):
        high, low, duration, noise = values
        rng = random.Random(7331 + idx)
        samples = array.array("h")
        phase = 0.0
        filtered = 0.0
        rate = 24000
        for n in range(round(rate * duration)):
            t = n / rate
            u = t / duration
            phase += math.tau * (low + (high - low) * math.exp(-5 * u)) / rate
            filtered = 0.63 * filtered + 0.37 * rng.uniform(-1, 1)
            env = min(1.0, t / 0.003) * math.exp(-5.4 * u) * min(1.0, (1 - u) * 24)
            tone = (
                math.sin(phase)
                + 0.23 * math.sin(phase * 2.03)
                + 0.12 * math.sin(phase * (2.7 + 0.1 * idx))
            )
            if idx in (1, 4, 7):
                tone *= 0.68 + 0.32 * math.cos(2 * math.pi * t * (65 + idx * 3))
            wavelet = (tone * (1 - noise) + 2 * filtered * noise) * env
            samples.append(round(25500 * math.tanh(wavelet)))
        with wave.open(str(SOUND / (name + ".wav")), "wb") as w:
            w.setparams((1, 2, rate, 0, "NONE", "not compressed"))
            w.writeframes(samples.tobytes())


if __name__ == "__main__":
    sheet()
    station()
    voices()
