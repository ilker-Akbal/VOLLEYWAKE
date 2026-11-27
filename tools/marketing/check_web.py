"""Launch isolated Chromium test contexts and exercise the local HTML without network access."""

import argparse
import json
import re
from html.parser import HTMLParser
from urllib.parse import unquote, urlsplit

from media_tools import ROOT
from PIL import Image
from playwright.sync_api import sync_playwright

SITE = ROOT / "marketing/website"
PREVIEW = ROOT / "marketing/preview"
EVIDENCE = ROOT / "build/phase-10/0.10.1/qa/web"


class Links(HTMLParser):
    def __init__(self):
        super().__init__()
        self.refs = []
        self.ids = set()

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        self.refs.extend(attrs[k] for k in ("src", "href", "poster") if attrs.get(k))
        if attrs.get("id"):
            self.ids.add(attrs["id"])


def links():
    count = 0
    cache = {}

    def parse(path):
        if path not in cache:
            h = Links()
            h.feed(path.read_text(encoding="utf8"))
            cache[path] = h
        return cache[path]

    for path in [*SITE.rglob("*.html"), PREVIEW / "index.html"]:
        for ref in parse(path).refs:
            u = urlsplit(ref)
            if u.scheme in ("http", "https"):
                continue
            target = (path.parent / unquote(u.path)).resolve() if u.path else path
            if not target.is_file():
                raise FileNotFoundError((path, ref))
            if (
                u.fragment
                and target.suffix == ".html"
                and u.fragment not in parse(target).ids
            ):
                raise ValueError((path, ref))
            count += 1
    for css in (SITE / "site.css", PREVIEW / "review.css"):
        for ref in re.findall(r"url\(([^)]+)\)", css.read_text(encoding="utf8")):
            assert (css.parent / ref.strip("'\"")).is_file(), ref
            count += 1
    return count


def exercise(executable, complete):
    EVIDENCE.mkdir(parents=True, exist_ok=True)
    result = {"local_links": links() if complete else None, "contexts": []}
    manifest = json.loads(
        (ROOT / "marketing/trailers/sources.json").read_text(encoding="utf8")
    )
    assert manifest["version"] in {"0.9.1","0.10.0","0.10.1"}
    videos = {take["language"]: take["trailer"] for take in manifest["takes"]}
    external = []
    with sync_playwright() as runner:
        browser = runner.chromium.launch(executable_path=executable, headless=True)
        for lang in ("en", "tr"):
            for width, height in [(320, 720), (390, 844), (768, 1024), (1440, 900)]:
                context = browser.new_context(
                    viewport={"width": width, "height": height},
                    device_scale_factor=1,
                    offline=True,
                )
                page = context.new_page()
                failures = []
                page.on("pageerror", lambda error, errors=failures: errors.append(str(error)))
                page.on(
                    "request",
                    lambda req: (
                        external.append(req.url)
                        if req.url.startswith(("http:", "https:"))
                        else None
                    ),
                )
                home = SITE / ("tr" if lang == "tr" else "") / "index.html"
                page.goto(home.as_uri())
                video = videos[lang]
                page.evaluate("document.fonts.ready")
                assert page.locator("html").get_attribute("lang") == lang
                assert page.evaluate(
                    "document.documentElement.scrollWidth <= innerWidth"
                ), (lang, width)
                assert (
                    page.locator("h1").is_visible()
                    and page.locator(".shots a").count() == 6
                )
                if width in (390, 1440):
                    pic = page.screenshot(animations="disabled")
                    import io

                    Image.open(io.BytesIO(pic)).convert("RGB").save(
                        EVIDENCE / f"website-{lang}-{width}.webp", quality=87
                    )
                # Browser must open local thumbnails, play the local H.264, switch locale and serve support.
                page.locator(".shots a").first.click()
                assert page.locator("dialog").is_visible()
                assert page.locator("dialog img").evaluate(
                    "(e)=>e.decode().then(()=>e.naturalWidth>0)"
                )
                page.keyboard.press("Escape")
                assert not page.locator("dialog").is_visible()
                page.locator("[data-play]").click()
                page.wait_for_function(
                    "document.querySelector('video').currentTime > 0.10", timeout=8000
                )
                assert page.locator("video").evaluate(
                    "(e,info)=>e.videoWidth === info.size[0] && e.videoHeight === info.size[1] && Math.abs(e.duration - info.duration_seconds) < 0.09",
                    video,
                )
                page.locator("video").evaluate("(e)=>e.pause()")
                page.locator(".languages a").nth(0 if lang == "tr" else 1).click()
                assert page.locator("html").get_attribute("lang") != lang
                page.locator(".footer nav a").first.click()
                assert page.locator('a[download][href="feedback.txt"]').is_visible()
                assert not failures, failures
                result["contexts"].append(
                    {
                        "language": lang,
                        "viewport": [width, height],
                        "offline": True,
                        "video_playing": True,
                        "gallery_keyboard": True,
                        "no_horizontal_overflow": True,
                    }
                )
                context.close()
        context = browser.new_context(
            viewport={"width": 390, "height": 844}, offline=True
        )
        page = context.new_page()
        page.goto((PREVIEW / "index.html").as_uri())
        for lang in ("en", "tr"):
            page.select_option("#locale", lang)
            assert page.locator("#posters a").count() == 6
            assert (
                page.locator("#trailer").get_attribute("href")
                == f"../website/media/{lang}/trailer.mp4"
            )
            for thumb in page.locator("#posters img").all():
                assert thumb.evaluate(
                    "(img)=>img.decode().then(()=>img.naturalWidth>0)"
                )
            page.locator("#film").evaluate("(v)=>{v.muted=true;return v.play()}")
            page.wait_for_function("document.querySelector('#film').currentTime>0.10")
            page.locator("#film").evaluate("(v)=>v.pause()")
            assert page.evaluate("document.documentElement.scrollWidth<=innerWidth")
        result["gallery"] = {
            "localized_trailers": 2,
            "localized_posters": 12,
            "offline": True,
        }
        assert not external, external
        browser.close()
    result["third_party_requests"] = len(external)
    (EVIDENCE / "web-checks.json").write_text(
        json.dumps(result, indent=2) + "\n", encoding="utf8"
    )
    print(
        "Offline layout/video checks passed:",
        len(result["contexts"]),
        "plus the campaign gallery. Local links:",
        result["local_links"],
    )


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument(
        "--chrome", default="C:/Program Files/Google/Chrome/Application/chrome.exe"
    )
    p.add_argument("--visual-only", action="store_true")
    args = p.parse_args()
    exercise(args.chrome, not args.visual_only)
