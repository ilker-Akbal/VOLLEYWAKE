"""Generate editable composition guides for physical iOS captures."""

from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "marketing/store/apple/templates"
# Portrait pixel dimensions selected from Apple's screenshot specifications.
DEVICES = (
    ("iphone-dynamic-medium", "iPhone / Dynamic Island / medium", 1206, 2622),
    ("iphone-dynamic-large", "iPhone / Dynamic Island / large", 1320, 2868),
    ("iphone-face-large", "iPhone / Face ID / large", 1284, 2778),
    ("ipad-13", "iPad / 13 inch", 2064, 2752),
    ("ipad-13-alternate", "iPad / 13 inch", 2048, 2732),
    ("ipad-11", "iPad / 11 inch", 1668, 2420),
    ("iphone-duo-outer", "iPhone Duo / outer", 1398, 2034),
    ("iphone-duo-inner", "iPhone Duo / inner", 2007, 2853),
)


def template(label, width, height):
    scale = 0.77
    frame_w, frame_h = round(width * scale), round(height * scale)
    left, top = (width - frame_w) // 2, round(height * 0.18)
    right, bottom = left + frame_w, top + frame_h
    margin = round(width * 0.055)
    middle = top + frame_h // 2
    guide_left = left + round(width * 0.035)
    gap = round(width * 0.013)
    label_size = round(width * 0.023)
    font = "Arial, Helvetica, sans-serif"
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">
  <title>Screenshot template · {escape(label)} · {width} × {height}</title>
  <desc>Production guide with an empty frame for real Apple device footage. No game screenshot is embedded.</desc>
  <rect width="{width}" height="{height}" fill="#0b1420"/>
  <g id="editorial-caption" fill="#f5f2e8" font-family="{font}">
    <text x="{margin}" y="{round(height * 0.061)}" font-size="{label_size}" letter-spacing="{round(width * .002)}" fill="#55e8d0">CAPTURE LAYOUT</text>
    <text id="headline" x="{margin}" y="{round(height * .125)}" font-size="{round(width * .073)}" font-weight="700">Catch their attacks.</text>
  </g>
  <g id="capture-slot">
    <desc>Replace this rectangle with a native full-frame image at the same x, y, width and height. Keep preserveAspectRatio="xMidYMid meet".</desc>
    <rect id="replace-with-native-image" x="{left}" y="{top}" width="{frame_w}" height="{frame_h}" fill="#14262c"/>
  </g>
  <g id="production-guides" font-family="{font}">
    <rect x="{left}" y="{top}" width="{frame_w}" height="{frame_h}" fill="none" stroke="#427170" stroke-width="{round(width * .002)}" stroke-dasharray="12 14"/>
    <path d="M {left} {top} L {right} {bottom} M {right} {top} L {left} {bottom}" stroke="#26444c" stroke-width="{round(width * .002)}"/>
    <rect x="{left + gap}" y="{middle - label_size * 3}" width="{frame_w - 2 * gap}" height="{label_size * 6}" fill="#14262c"/>
    <g>
      <text x="{guide_left}" y="{middle - gap}" font-size="{round(width * .034)}" font-weight="700" fill="#f5f2e8">Physical device capture required</text>
      <text x="{guide_left}" y="{middle + label_size * 1.5:.0f}" font-size="{label_size}" fill="#a1bbbe">{escape(label)} · {width} × {height}</text>
    </g>
    <text x="{margin}" y="{round(height * .976)}" font-size="{label_size}" fill="#ffd071">LAYOUT GUIDE · DO NOT SUBMIT</text>
  </g>
</svg>
'''


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for slug, label, width, height in DEVICES:
        path = OUT / f"{slug}-{width}x{height}.svg"
        path.write_text(template(label, width, height), encoding="utf-8")
    print(f"{len(DEVICES)} Apple device templates")


if __name__ == "__main__":
    main()
