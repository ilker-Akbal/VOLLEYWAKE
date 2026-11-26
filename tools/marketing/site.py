"""Build a portable bilingual static site. Relative links also work from file://."""

from html import escape
import os
from pathlib import Path
import re
import shutil
from PIL import Image
from fontTools.ttLib import TTFont
from media_tools import ROOT, BUILD

MARKET = ROOT / "marketing"
SITE = MARKET / "website"
COPY = {
    "en": {
        "nav": ["Gameplay", "Screenshots", "Support"],
        "skip": "Skip to content",
        "genre": "One-finger arcade",
        "top": ["THEIR AMMO.", "YOUR WEAPON."],
        "lead": "Catch enemy fire with your shield. Aim with one finger, then lift it to send a volley back.",
        "watch": "Watch the trailer",
        "gallery": "See the screenshots",
        "film": "Gameplay trailer",
        "play": "Catch. Aim. Return.",
        "about": "Your shield is your ammunition supply. A well-timed catch fills the reservoir. Hold your aim a beat longer to line up the return.",
        "verbs": [
            ("Catch", "Meet incoming fire with the arc of your shield."),
            ("Aim", "Drag around the core to face your target."),
            ("Return", "Lift your finger to fire the energy you stored."),
        ],
        "screens": "Inside the arena",
        "gallerydesc": "Follow a catch, a counterattack and a power combination, then step into the Hangar.",
        "alts": [
            "A timed shield catch in Classic",
            "A perfect return striking its target",
            "The equipped Split, Chain, Fusion and Echo powers in Endless",
            "The Warden in Boss Rush",
            "Solar Forge core preview in the Hangar",
            "Boss Rush selected from the mode menu",
        ],
        "close": "Close image",
        "status": "Platform status",
        "platforms": [
            (
                "Android",
                "Local 0.6.0 test builds are available to invited testers. The public Play listing is in preparation.",
            ),
            (
                "iOS",
                "Store materials are in preparation. A device-tested iOS build and a TestFlight invitation are pending.",
            ),
        ],
        "questions": "Before you play",
        "faq": [
            [
                "Can I play offline?",
                "Yes. Classic, Endless, Boss Rush and Challenges run locally. The player-test kit is ad-free.",
            ],
            [
                "What can I unlock?",
                "Play earns crystals for the Hangar. Four shield profiles and sixteen cosmetics change your loadout and appearance. Eight powers have two ranks each.",
            ],
            [
                "Are there ads?",
                "The Android developer verification build offers an optional rewarded Google test ad after eligible results. Live ads are off. The core game has no forced ads.",
            ],
            [
                "Which phones have been tested?",
                "Android emulators ran the game. In a 16 KiB release test, combat windows measured about 39–49 FPS with a 60 FPS target. Sustained performance on physical phones and iPhone gameplay are awaiting device tests.",
            ],
        ],
        "support": "Support",
        "privacy": "Privacy",
        "press": "Download press kit",
        "credit": "Volleywake is a proposed title for GeriGonder 0.6.0.",
        "helphead": "Player support",
        "helplead": "If you received an invited build, use the same contact channel to reach the person who supplied it. A public publisher address will be added before launch.",
        "help": [
            [
                "Controls and progress",
                "Hold near an incoming shot, drag to aim, and lift your finger to return it. Open the Hangar from the main menu. Your progress stays on the device.",
            ],
            [
                "Report a problem",
                "Include the game version, language, mode and what you did immediately before the issue. Describe what appeared and what you expected. If you share a screenshot, remove notifications and identifying details.",
            ],
            [
                "Data and contact",
                "The privacy draft describes each build, how to remove local data and the publisher fields still being completed. No automatic report is sent by this site.",
            ],
        ],
        "template": "Download issue template",
        "kit": "For press and creators",
        "kittext": "Download the logo, game facts, screenshots and captured gameplay with media usage notes. The kit documents the provisional title, platform tests and publisher details still to be confirmed.",
        "qa": "This is a development build. No human player sessions or revenue have been recorded. Captures use a seeded pilot in the actual game.",
        "templatebody": "Game version and build:\nLanguage / mode:\nDevice class (optional):\nSteps to reproduce:\nWhat I saw:\nWhat I expected:\n",
    },
    "tr": {
        "nav": ["Oynanış", "Görüntüler", "Destek"],
        "skip": "İçeriğe geç",
        "genre": "Tek parmakla arcade",
        "top": ["ONLARIN MÜHİMMATI.", "SENİN SİLAHIN."],
        "lead": "Düşman ateşini kalkanınla yakala. Tek parmakla nişan al, sonra parmağını kaldırıp salvoyu geri gönder.",
        "watch": "Fragmanı izle",
        "gallery": "Görüntülere bak",
        "film": "Oynanış fragmanı",
        "play": "Yakala. Nişan al. Geri gönder.",
        "about": "Kalkanın aynı zamanda mühimmat kaynağın. Doğru anda yakaladığın atış hazneyi doldurur. Karşı atış için kalkanı hedefe çevir.",
        "verbs": [
            ("Yakala", "Kalkan yayını gelen atışla buluştur."),
            ("Nişan al", "Parmağını çekirdeğin etrafında sürükle."),
            ("Geri gönder", "Parmağını kaldırıp biriktirdiğin enerjiyi ateşle."),
        ],
        "screens": "Arenanın içinden",
        "gallerydesc": "Yakalamayı, karşı atışı ve birleşen güçleri gör. Ardından Hangar’a göz at.",
        "alts": [
            "Klasik modda doğru anda yakalanan atış",
            "Hedefe isabet eden kusursuz karşılık",
            "Sonsuz modda Bölünme, Zincir, Füzyon ve Yankı güçleri",
            "Boss Serisi’nde Muhafız",
            "Hangar’da güneş çekirdeği önizlemesi",
            "Mod menüsünde Boss Serisi seçimi",
        ],
        "close": "Görüntüyü kapat",
        "status": "Platform durumu",
        "platforms": [
            (
                "Android",
                "Davetli testçiler için yerel 0.6.0 paketleri hazır. Herkese açık Play sayfası hazırlanıyor.",
            ),
            (
                "iOS",
                "Mağaza materyalleri hazırlanıyor. Cihazda doğrulanmış iOS sürümü ve TestFlight daveti bekleniyor.",
            ),
        ],
        "questions": "Oynamadan önce",
        "faq": [
            [
                "Çevrimdışı oynayabilir miyim?",
                "Evet. Klasik, Sonsuz, Boss Serisi ve Mücadeleler cihazda çalışır. Oyuncu test kiti reklamsızdır.",
            ],
            [
                "Nelerin kilidini açabilirim?",
                "Oynayarak Hangar için kristal kazanırsın. Dört kalkan profili ve 16 kozmetik, ekipman ve görünüm seçenekleri sunar. Sekiz gücün her biri iki kademelidir.",
            ],
            [
                "Oyunda reklam var mı?",
                "Android geliştirici doğrulama sürümü, uygun tur sonuçlarında isteğe bağlı ödüllü Google test reklamı sunar. Canlı reklam kapalıdır. Temel oyunda zorunlu reklam yoktur.",
            ],
            [
                "Hangi telefonlarda denendi?",
                "Oyun Android emülatörlerinde çalıştı. 16 KiB release testinde 60 FPS hedefiyle savaş pencerelerinde yaklaşık 39–49 FPS ölçüldü. Fiziksel telefonda uzun süreli performans ve iPhone oynanışı cihaz testini bekliyor.",
            ],
        ],
        "support": "Destek",
        "privacy": "Gizlilik",
        "press": "Basın kitini indir",
        "credit": "Volleywake, GeriGonder 0.6.0 için önerilen addır.",
        "helphead": "Oyuncu desteği",
        "helplead": "Davetli bir sürüm aldıysan, paketi gönderen kişiye daveti aldığın kanaldan ulaşabilirsin. Yayıncının genel destek adresi lansmandan önce eklenecek.",
        "help": [
            [
                "Kontroller ve ilerleme",
                "Gelen atışa doğru basılı tut, nişan almak için sürükle ve karşılık vermek için kaldır. Hangar’a ana menüden ulaşabilirsin. İlerlemen cihazda saklanır.",
            ],
            [
                "Bir sorun bildir",
                "Oyun sürümünü, dili, modu ve sorun öncesindeki adımlarını belirt. Ne gördüğünü ve ne beklediğini yaz. Ekran görüntüsü paylaşacaksan bildirimleri ve kişisel bilgileri kaldır.",
            ],
            [
                "Veriler ve iletişim",
                "Gizlilik taslağı her paketin veri davranışını, cihazdaki verileri silmeyi ve yayıncıdan beklenen bilgileri açıklar. Site otomatik rapor göndermez.",
            ],
        ],
        "template": "Sorun bildirim şablonunu indir",
        "kit": "Basın ve içerik üreticileri",
        "kittext": "Logo, oyun bilgileri, ekran görüntüleri, gerçek oynanış videoları ve kullanım koşulları aynı kitte. Geçici marka adı, platform testleri ve yayıncıdan beklenen bilgiler de yer alır.",
        "qa": "Bu bir geliştirme sürümüdür. Gerçek oyuncu oturumu ve gelir sıfırdır. Çekimler gerçek oyunda aynı tohumla çalışan bir pilot kullanır.",
        "templatebody": "Oyun sürümü ve paket:\nDil / mod:\nCihaz sınıfı (isteğe bağlı):\nSorunu oluşturma adımları:\nGördüğüm sonuç:\nBeklediğim sonuç:\n",
    },
}


def loc(lang, kind):
    return SITE / ("tr" if lang == "tr" else "") / kind / "index.html"


def link(page, target):
    return Path(os.path.relpath(target, page.parent)).as_posix()


def img_to_webp(path, dest, width):
    with Image.open(path) as frame:
        frame.thumbnail((width, round(width * 2.3)), Image.Resampling.LANCZOS)
        frame.convert("RGB").save(dest, "WEBP", quality=85, method=5)


def markdown(text):
    def inline(line):
        return re.sub(
            r"\[([^\]]+)\]\((https?://[^)]+)\)", r'<a href="\2">\1</a>', escape(line)
        )

    output = []
    for block in text.strip().split("\n\n"):
        block = block.strip()
        if not block:
            continue
        tag = (
            "h1" if block.startswith("# ") else "h2" if block.startswith("## ") else "p"
        )
        value = re.sub(r"^#{1,2} ", "", block)
        output.append(f"<{tag}>{inline(value)}</{tag}>")
    return "\n".join(output)


def page(lang, kind):
    c = COPY[lang]
    path = loc(lang, kind)

    def url(target):
        return link(path, target)

    def home(fragment=""):
        return url(loc(lang, "")) + fragment

    def alt(language):
        current = ' aria-current="page"' if language == lang else ""
        return f'<a lang="{language}" hreflang="{language}"{current} href="{url(loc(language, kind))}">{language.upper()}</a>'

    brand = f'<a class="brand" href="{home()}" aria-label="Volleywake"><img src="{url(SITE / "media/logo.svg")}" width="205" height="40" alt="Volleywake"></a>'
    header = f'<a class="skip" href="#main">{c["skip"]}</a><header class="top"><div class="wrap">{brand}<nav aria-label="Menu"><a href="{home("#trailer")}">{c["nav"][0]}</a><a href="{home("#gallery")}">{c["nav"][1]}</a><a class="optional" href="{url(loc(lang, "support"))}">{c["support"]}</a><span class="languages">{alt("en")}{alt("tr")}</span></nav></div></header>'
    foot = f'<footer class="footer"><div class="wrap"><p>{c["credit"]}</p><nav><a href="{url(loc(lang, "support"))}">{c["support"]}</a><a href="{url(loc(lang, "privacy"))}">{c["privacy"]}</a><a download href="{url(SITE / "press/GeriGonder-PressKit.zip")}">{c["press"]}</a></nav></div></footer>'
    if kind == "":
        cards = "".join(
            f'<a href="{url(SITE / "media" / lang / f"{i:02}.webp")}"><img loading="lazy" width="630" height="1120" src="{url(SITE / "media" / lang / f"{i:02}.webp")}" alt="{escape(label)}"></a>'
            for i, label in enumerate(c["alts"], 1)
        )
        mechanics = "".join(
            f'<li><i aria-hidden="true"></i><strong>{a}</strong><span>{b}</span></li>'
            for a, b in c["verbs"]
        )
        platforms = "".join(
            f"<div><h3>{a}</h3><p>{b}</p></div>" for a, b in c["platforms"]
        )
        questions = "".join(
            f"<details><summary>{a}</summary><p>{b}</p></details>" for a, b in c["faq"]
        )
        title = "Volleywake · " + c["genre"]
        content = f'''<main id="main"><section class="hero {lang}"><div class="wrap"><p class="eyebrow">{c["genre"]}</p><h1>{c["top"][0]}<span>{c["top"][1]}</span></h1><p class="intro">{c["lead"]}</p><div class="actions"><a class="cta" data-play href="#trailer"><i aria-hidden="true" class="play"></i>{c["watch"]}</a><a class="minor" href="#gallery">{c["gallery"]}</a></div></div></section>
<section class="story" id="trailer"><div class="wrap story-grid"><div class="cinema"><video controls playsinline preload="none" width="720" height="1280" aria-label="{c["film"]}" poster="{url(SITE / "media" / lang / "poster.webp")}"><source src="{url(SITE / "media" / lang / "trailer.mp4")}" type="video/mp4"><a href="{url(SITE / "media" / lang / "trailer.mp4")}">{c["film"]}</a></video></div><div class="story-copy"><p class="eyebrow">{c["film"]}</p><h2>{c["play"]}</h2><p>{c["about"]}</p><ul class="mechanics">{mechanics}</ul></div></div></section>
<section class="gallery" id="gallery"><div class="wrap"><div class="section-head"><h2>{c["screens"]}</h2><p>{c["gallerydesc"]}</p></div><div class="shots">{cards}</div></div></section>
<section class="release"><div class="wrap release-grid"><h2>{c["status"]}</h2><div class="status">{platforms}</div></div></section>
<section class="faq"><div class="wrap"><h2>{c["questions"]}</h2><div>{questions}</div></div></section></main><dialog class="lightbox" aria-label="{c["screens"]}"><div class="bar"><button type="button">{c["close"]}</button></div><img alt=""></dialog>'''
    elif kind == "privacy":
        title = c["privacy"] + " · Volleywake"
        text = (MARKET / "store" / f"policy-{lang}.md").read_text(encoding="utf8")
        content = f'<main class="support" id="main"><div class="wrap"><article>{markdown(text)}</article></div></main>'
    else:
        title = c["helphead"] + " · Volleywake"
        blocks = "".join(f"<h2>{a}</h2><p>{b}</p>" for a, b in c["help"])
        content = f'<main class="support" id="main"><div class="wrap"><article><p class="eyebrow">Volleywake</p><h1>{c["helphead"]}</h1><p>{c["helplead"]}</p>{blocks}<a download href="feedback.txt">{c["template"]}</a><h2>{c["kit"]}</h2><p>{c["kittext"]} {c["qa"]}</p><a class="cta" download href="{url(SITE / "press/GeriGonder-PressKit.zip")}">{c["press"]}</a></article></div></main>'
    path.parent.mkdir(parents=True, exist_ok=True)
    if kind == "support":
        (path.parent / "feedback.txt").write_text(c["templatebody"], encoding="utf8")
    path.write_text(
        f'<!doctype html>\n<html lang="{lang}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><meta name="description" content="{escape(c["lead"])}"><meta name="theme-color" content="#0b1822"><title>{title}</title><link rel="icon" href="{url(SITE / "media/symbol.svg")}"><link rel="stylesheet" href="{url(SITE / "site.css")}"><script defer src="{url(SITE / "site.js")}"></script></head><body>{header}{content}{foot}</body></html>\n',
        encoding="utf8",
    )


def build():
    fonts = SITE / "fonts"
    media = SITE / "media"
    fonts.mkdir(parents=True, exist_ok=True)
    media.mkdir(parents=True, exist_ok=True)
    for source, dest in [
        ("Barlow-Regular", "barlow"),
        ("BarlowCondensed-Bold", "condensed"),
        ("SpaceMono-Regular", "space"),
    ]:
        font = TTFont(ROOT / "assets/fonts" / (source + ".ttf"))
        font.flavor = "woff2"
        font.save(fonts / (dest + ".woff2"))
    for file in (ROOT / "assets/fonts").glob("*-OFL.txt"):
        shutil.copyfile(file, fonts / file.name)
    for src, name in [
        (MARKET / "brand/lockup-dark.svg", "logo.svg"),
        (MARKET / "brand/symbol.svg", "symbol.svg"),
        (MARKET / "store/feature/clean.svg", "key-art.svg"),
    ]:
        shutil.copyfile(src, media / name)
    for lang in COPY:
        (media / lang).mkdir(parents=True, exist_ok=True)
        img_to_webp(
            BUILD / f"stills/phone/{lang}/perfect-return.png",
            media / lang / "poster.webp",
            720,
        )
        for kind in ("", "support", "privacy"):
            page(lang, kind)


if __name__ == "__main__":
    build()
