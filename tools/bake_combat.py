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
    for style in range(4):
        for index, (color, head) in enumerate(zip(COLORS, heads)):
            glow = ("0.35", "0.12", "0.55", "0.32")[style]
            core = ("#f5ffff", "none", "#fffcee", "#fffced")[style]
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
            if index == 1:
                detail += path("M66 32 L94 26 121 26 135 32 121 38 94 38Z", "#a96124", "#ffe09c", 2)
                detail += path("M93 28 H119 L129 32 H94Z", "#ffefbd")
            if index == 3:
                detail += path("M72 27 L85 26 83 16 107 24 121 25 142 32 121 39 107 40 83 48 85 38 72 37Z", "#293e4e", "#f4cea4", 2.2)
                detail += path("M88 29 H122 L138 32 H89Z", "#fff7cf")
                detail += path("M105 25 L114 25 110 39 102 39Z", "#ed7354")
                detail += path("M76 27 L49 32 76 37 84 32Z", "#f6a04a")
            if style == 3:
                # A fork, rails, crosspiece or petal changes each silhouette even in grayscale.
                glyph = [
                    "M60 32 L83 17 110 19 95 27 76 32 95 37 110 45 83 47Z",
                    "M53 28 L78 17 111 17 96 24 78 24Z M53 36 L78 40 96 40 111 47 78 47Z",
                    "M20 24 H107 L129 15 139 21 116 28 H20Z M20 40 H107 L129 49 139 43 116 36 H20Z",
                    "M79 24 L99 9 116 12 108 24Z M79 40 L99 55 116 52 108 40Z",
                    "M59 27 L78 7 102 12 83 21Z M69 37 L89 55 106 49 88 40Z",
                    "M86 28 L98 9 115 13 101 22Z M108 46 L129 49 139 34 128 40Z",
                    "M80 29 L95 10 99 21 113 4 112 24Z M80 35 L95 54 99 43 113 60 112 40Z",
                    "M76 21 L107 11 122 18 101 22Z M76 43 L107 53 122 46 101 42Z",
                    "M12 25 H101 L125 15 138 23 110 29Z M12 39 H101 L125 49 138 41 110 35Z",
                    "M63 25 L79 13 114 16 99 24Z M63 39 L79 51 114 48 99 40Z",
                ][index]
                detail += path(glyph, "#e1ffff" if index in (0,4,6,9) else "#ffe6ad", "#172638", 2)
            cells.append(
                f'<g transform="translate({index * 160} {style * 64})">{tail}<g opacity="{glow}">{path(head, "none", "#" + color, 8)}</g>{detail}</g>'
            )
    defs = "".join(
        f'<linearGradient id="t{i}"><stop stop-color="#{c}" stop-opacity="0"/><stop offset=".63" stop-color="#{c}" stop-opacity=".5"/><stop offset="1" stop-color="#{c}"/></linearGradient>'
        for i, c in enumerate(COLORS)
    )
    (ART / "ordnance.svg").write_text(
        svg(1600, 256, "<defs>" + defs + "</defs>" + "".join(cells)), encoding="utf8"
    )


def evolved_barrels():
    # A visible negative space at each muzzle survives downsampling to 360 px.
    housings = [
        ("M9 36 37 10 73 10 96 18 150 13 146 23 99 29 153 32 157 38 99 43 148 50 152 60 93 54 72 63 35 61Z","M42 27 73 19 109 23 72 29Z M42 45 73 53 109 49 72 43Z","#7dffe4"),
        ("M8 36 26 12 62 5 89 12 99 19 151 19 155 25 104 30 158 32 158 40 104 43 154 48 150 54 96 53 80 65 38 63 19 53Z","M45 13 54 12 52 60 43 59Z M61 12 69 13 68 60 59 60Z M78 15 85 19 83 54 75 58Z","#ffb34f"),
        ("M8 36 30 16 65 14 81 7 157 7 150 19 99 25 72 29 83 36 72 43 99 47 150 53 157 65 81 65 65 58 30 55Z","M77 20 95 13 150 11 142 16 95 21Z M77 52 95 51 142 56 150 61 95 59Z","#a8b5ff"),
        ("M9 36 31 12 60 6 81 14 146 11 156 19 151 29 89 32 82 36 89 40 151 43 156 53 146 61 81 58 60 66 31 60Z","M69 17 138 16 145 20 137 24 76 25Z M73 47 138 47 145 52 137 56 69 55Z","#ffc16d"),
        ("M9 36 31 15 64 11 98 4 141 8 155 23 140 20 117 14 91 25 81 36 91 47 117 58 140 52 155 49 141 64 98 68 64 61 31 57Z","M50 36 67 19 82 18 69 33 81 33 62 53 66 38Z","#74f1ff"),
        ("M9 36 29 13 55 5 89 9 108 19 143 14 154 20 135 30 107 33 107 40 136 44 155 52 144 59 107 53 89 64 55 68 29 59Z","M54 16 77 12 94 22 99 36 88 53 67 60 49 49 44 32Z","#ff85ca"),
        ("M7 36 29 17 55 11 74 3 81 18 113 5 107 23 152 12 138 31 157 36 138 41 152 60 107 49 113 67 81 54 74 69 55 61 29 55Z","M42 36 69 17 64 31 123 20 78 36 123 52 65 41 69 56Z","#a6f0ff"),
        ("M8 36 32 13 73 13 138 3 154 9 122 23 156 22 150 31 128 36 150 41 156 50 122 49 154 63 138 69 73 59 32 59Z","M65 27 111 16 128 15 90 29Z M65 45 90 43 128 57 111 56Z","#ffd978"),
        ("M9 36 37 19 63 18 80 7 100 8 110 20 152 23 157 28 109 30 102 36 110 42 157 44 151 50 109 52 99 65 79 64 62 54 37 53Z","M75 23 84 14 94 14 104 24 94 22 82 25Z M75 49 83 47 94 50 104 48 94 59 84 59Z","#ffe099"),
        ("M8 36 32 16 60 13 94 4 123 9 106 24 143 20 157 27 124 36 157 45 143 52 106 48 123 63 94 68 60 59 32 56Z","M52 25 87 13 106 13 82 25Z M52 47 82 47 106 59 87 59Z","#99ffbd"),
    ]
    result = []
    for slot, (hull, inlay, color) in enumerate(housings):
        body = path(hull,"#29394b","#d3dfdf",2.8)
        body += path(inlay,color)
        body += path("M22 36 39 26 58 27 67 36 57 45 39 46Z","#112538","#7797a1",2)
        body += ring(49,36,5,color,2,"#eafffa")
        if slot == 5:
            body += ring(72,35,13,"#ffe8f8",3,"#914d86") + ring(72,35,6,"#ffe2fa",2,"#fff5f8")
        result.append(f'<g transform="translate({slot%4*160} {328+slot//4*72})">{body}</g>')
    return "".join(result)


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
            544,
            defs + "".join(cells) + f'<g transform="translate(0 256)">{barrel}</g>' + evolved_barrels(),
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
            if name == "gatling":
                wavelet += math.sin(2*math.pi*137*t)*math.exp(-61*t)*0.66 + filtered*math.exp(-190*abs(t-0.022))*0.55
            elif name == "railgun":
                wavelet += 0.85*math.sin(2*math.pi*(111*t-95*t*t))*math.exp(-14*t) + 0.32*math.sin(2*math.pi*1110*t)*math.exp(-37*t)
            samples.append(round(25500 * math.tanh(wavelet)))
        with wave.open(str(SOUND / (name + ".wav")), "wb") as w:
            w.setparams((1, 2, rate, 0, "NONE", "not compressed"))
            w.writeframes(samples.tobytes())


def boss_sound():
    rate = 22050
    rng = random.Random(1027)
    buf = array.array("h")
    noise = 0.0
    for n in range(round(rate * 0.64)):
        t = n / rate
        noise = 0.84 * noise + 0.16 * rng.uniform(-1, 1)
        snap = math.exp(-32*t) + (0.65*math.exp(-48*(t-0.115)) if t>=0.115 else 0)
        low = math.sin(2*math.pi*(95*t-51*t*t))*math.exp(-6.4*t)
        metal = math.sin(2*math.pi*416*t)*math.exp(-21*t)
        amp = min(1,t*330)*min(1,(0.64-t)*35)
        buf.append(round(25000*amp*math.tanh(0.81*low + 2.3*noise*snap + 0.20*metal)))
    with wave.open(str(SOUND / "commander_break.wav"),"wb") as stream:
        stream.setparams((1,2,rate,0,"NONE","not compressed"))
        stream.writeframes(buf.tobytes())


if __name__ == "__main__":
    sheet()
    station()
    voices()
    boss_sound()
