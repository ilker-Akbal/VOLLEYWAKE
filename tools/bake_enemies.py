"""Bake the enemy fleet into a single SVG atlas from the project's original silhouettes."""
from pathlib import Path
from xml.etree import ElementTree as ET

ART = Path(__file__).resolve().parents[1] / "assets/art"
BASE = ("shooter", "burst", "heavy", "boss", "sniper", "prism", "pulse", "architect")
# The prow faces +X. Hull, equipment and center details distinguish the six additional roles.
SHIPS = (
    ("#ff897b", "M-38-29 -17-24 2-13 30-24 46-16 25-2 43 8 28 20 3 13 -17 24 -38 29 -26 4Z",
     "M-27-18 -7-14 17-1 -8 15 -26 19 -14 2Z", "M2-4 17 0 2 4Z"),
    ("#f3ad6a", "M-31-28 -7-18 18-10 40 0 18 10 -7 18 -31 28 -21 0Z",
     "M-23-15 5-7 27 0 5 7 -23 15 -11 0Z", "M-2-3 12 0 -2 3Z"),
    ("#ff735e", "M-31-18 -17-35 12-34 30-17 40 0 30 17 12 34 -17 35 -31 18 -43 10 -35 0 -43-10Z",
     "M-9-23 12-20 24-6 24 7 12 20 -9 23 -24 9 -24-9Z", "M8-16 2-2 13-2 -3 16 0 4 -12 4Z"),
    ("#efa177", "M-33-31 7-26 16-15 37-14 48-6 48 6 37 14 16 15 7 26 -33 31 -41 13 -32 0 -41-13Z",
     "M-27-17 5-15 15-6 42-5 42 5 15 6 5 15 -27 17 -18 0Z", "M14-2 43-2 43 2 14 2Z"),
    ("#c7a1ff", "M-40-16 -30-35 -8-23 9-26 39-32 25-9 38 0 25 9 39 32 9 26 -8 23 -30 35 -40 16 -23 0Z",
     "M-24-15 -2-20 18-7 18 7 -2 20 -24 15 -14 0Z", "M-9-9 5-13 14 0 5 13 -9 9 -15 0Z"),
    ("#8be7c6", "M-42-12 -28-28 -10-20 0-36 12-20 33-19 45 0 33 19 12 20 0 36 -10 20 -28 28 -42 12 -31 0Z",
     "M-28-12 4-17 22-9 30 0 22 9 4 17 -28 12 -20 0Z", "M-3-10 4-10 4-3 12-3 12 3 4 3 4 10 -3 10 -3 3 -10 3 -10-3 -3-3Z"),
)


def bake():
    ns = "http://www.w3.org/2000/svg"
    ET.register_namespace("", ns)
    atlas = ET.Element(f"{{{ns}}}svg", width="672", height="384", viewBox="0 0 672 384")
    for slot in range(len(BASE) + len(SHIPS)):
        cell = ET.SubElement(atlas, "g", transform=f"translate({slot % 7 * 96 + 48} {slot // 7 * 192 + 96})")
        if slot < len(BASE):
            old = ET.parse(ART / (BASE[slot] + ".svg")).getroot()
            x, y, w, h = map(float, old.get("viewBox").split())
            group = ET.SubElement(cell, "g", transform=f"scale({94 / max(w,h):.6f}) translate({-x-w/2:g} {-y-h/2:g})")
            group.extend(list(old))
            ET.SubElement(cell,"path",d="M-13 -4 L-2 -7 11 0 -2 7 -13 4 -5 0Z",fill="#ecded1",opacity=".86")
            continue
        color, hull, panel, light = SHIPS[slot - len(BASE)]
        ET.SubElement(cell, "path", d=hull, fill="#354353", stroke=color, **{"stroke-width":"3.8","stroke-linejoin":"round"})
        ET.SubElement(cell, "path", d=panel, fill=color, opacity=".76")
        ET.SubElement(cell, "path", d=light, fill="#fff5d7")
    ET.indent(atlas, space="  ")
    ET.ElementTree(atlas).write(ART / "enemy_fleet.svg", encoding="utf-8", xml_declaration=True)


if __name__ == "__main__":
    bake()
