"""Build a portable bilingual static site. Relative links also work from file://."""

import os
import re
import shutil
from html import escape
from pathlib import Path

from fontTools.ttLib import TTFont
from media_tools import ROOT

MARKET = ROOT / "marketing"
SITE = MARKET / "website"
COPY = {
    "en": {
        "nav": ["Gameplay", "Screenshots", "Support"],
        "skip": "Skip to content",
        "genre": "Orbital arcade roguelite",
        "top": ["BUILD.", "DEFEND.", "DOMINATE."],
        "lead": "Your station opens fire as ships enter orbit. Hold on the sniper lining up its shot, then let your guns pick the next target.",
        "watch": "Watch the trailer",
        "gallery": "See the screenshots",
        "film": "Gameplay trailer",
        "play": "Which threat goes first?",
        "about": "A Railgun can punch through ships in a line. A Frost Cannon slows a target so your other guns can finish it. Each wave gives you a new reason to change your priorities.",
        "verbs": [
            [
                "Target",
                "Hold a finger toward a threat to focus your station’s fire. Lift to resume automatic targeting.",
            ],
            [
                "Equip",
                "Defeated ships grant XP. Pick one of three upgrades to shape this battle.",
            ],
            [
                "Advance",
                "Clear a level, bank Credits and refit for the next fight. Your permanent upgrades carry forward.",
            ],
        ],
        "screens": "Inside the arena",
        "gallerydesc": "A live battle, an upgrade choice and a boss encounter from the 0.9.0 station campaign. Select a frame to see the full game screen.",
        "alts": [
            "The station firing on approaching ships in Neon Frontier",
            "Three in-battle upgrade choices after earning XP",
            "Weapons and support equipment for the station",
            "The station fighting a boss inside the arena",
            "The campaign map with the current level and earned stars",
            "Permanent station upgrades with their Credit costs",
        ],
        "close": "Close image",
        "status": "Platform status",
        "platforms": [
            [
                "Android and Windows",
                "Local development builds for invited testing. The Android research edition runs offline and is ad-free.",
            ],
            [
                "iOS",
                "An iPhone build, device footage and a TestFlight invitation are still pending.",
            ],
        ],
        "questions": "Before you play",
        "faq": [
            [
                "How does the campaign work?",
                "Play 300 levels across ten worlds. Clear level 10 to enter Endless and level 30 to start Boss Rush. Replay cleared levels for up to three stars.",
            ],
            [
                "What stays between battles?",
                "Credits pay for weapons, support attachments and permanent upgrades. XP choices last for the current battle. Crystals buy looks for the core, its shield and its projectile trails.",
            ],
            [
                "Can I play offline?",
                "Yes. Combat, career progress and equipment all run on the device. The Store and demo ads need a connection when used.",
            ],
            [
                "What does the Store offer?",
                "Six Crystal packs, a one-time starter pack with two cosmetics, and permanent ad removal. The platform store supplies prices. Live checkout is disabled in the development builds.",
            ],
            [
                "Where do ads appear?",
                "The Android monetization test edition can show demo banners on resting screens and an interstitial after every third eligible finish. Fullscreen ads are spaced at least two minutes apart. Rewarded ads are optional. Remove Ads covers banners and interstitials.",
            ],
        ],
        "support": "Support",
        "privacy": "Privacy",
        "press": "Press materials",
        "credit": "VOLLEYWAKE · 0.9.0 development build",
        "helphead": "Player support",
        "helplead": "If you received an invited build, use the same contact channel to reach the person who supplied it. A public publisher address will be added before launch.",
        "help": [
            [
                "Controls and progress",
                "The station fires automatically. Hold or drag toward a ship to give it priority. Release to let the station choose its next target. Open Upgrades to spend Credits. The map lets you replay earlier levels for stars.",
            ],
            [
                "Changing devices",
                "Career progress and both Crystal balances are local to your device. Use Restore Purchases with the same store account for permanent items. Deleting app data or reinstalling can erase consumable balances. Purchases do not transfer between platforms.",
            ],
            [
                "Report a problem",
                "Include the game version, language, mode and what you did immediately before the issue. Describe what appeared and what you expected. Remove notifications and identifying details before sharing screenshots.",
            ],
        ],
        "template": "Download issue template",
        "kit": "For press and creators",
        "kittext": "Download the VOLLEYWAKE logo and the trailer captured from version 0.9.0 on Windows.",
        "qa": "Credit the footage as a development build. English and Turkish captures use the game’s own interface.",
        "templatebody": "Game version and build:\nLanguage / mode:\nDevice class (optional):\nSteps to reproduce:\nWhat I saw:\nWhat I expected:\n",
    },
    "tr": {
        "nav": ["Oynanış", "Görüntüler", "Destek"],
        "skip": "İçeriğe geç",
        "genre": "Yörüngede arcade roguelite",
        "top": ["GELİŞTİR.", "SAVUN.", "HÜKMET."],
        "lead": "Gemiler yörüngeye girince istasyonun ateş açar. Atışa hazırlanan keskin nişancıya doğru basılı tut. Parmağını kaldırdığında sıradaki hedefi silahların seçer.",
        "watch": "Fragmanı izle",
        "gallery": "Görüntülere bak",
        "film": "Oynanış fragmanı",
        "play": "Önce hangi tehdidi vuracaksın?",
        "about": "Raylı top aynı hizadaki gemileri delebilir. Buz topu hedefi yavaşlatıp diğer silahlara zaman kazandırır. Her dalgada önce hangi gemiyi durduracağına karar verirsin.",
        "verbs": [
            [
                "Hedef seç",
                "Ateşi bir tehdide yöneltmek için ona doğru basılı tut. Otomatik hedeflemeye dönmek için parmağını kaldır.",
            ],
            [
                "Kuşan",
                "Yok ettiğin gemiler XP kazandırır. Üç seçenekten birini alıp o savaştaki donanımını değiştir.",
            ],
            [
                "İlerle",
                "Seviyeyi tamamla, kredi kazan ve sıradaki savaşa hazırlan. Kalıcı yükseltmelerin sonraki turlara taşınır.",
            ],
        ],
        "screens": "Arenanın içinden",
        "gallerydesc": "0.9.0 kariyerinden bir savaş, bir güç seçimi ve bir boss karşılaşması. Oyun ekranını büyütmek için görsele dokun.",
        "alts": [
            "Neon Sınırı’nda yaklaşan gemilere ateş eden istasyon",
            "XP kazanınca sunulan üç savaş içi güç seçeneği",
            "İstasyon için silah ve destek eklentileri",
            "Arenada bir boss ile savaşan istasyon",
            "Sıradaki seviyeyi ve kazanılan yıldızları gösteren kariyer haritası",
            "Kredi maliyetleriyle birlikte kalıcı istasyon yükseltmeleri",
        ],
        "close": "Görüntüyü kapat",
        "status": "Platform durumu",
        "platforms": [
            [
                "Android ve Windows",
                "Davetli testler için yerel geliştirme paketleri. Android araştırma sürümü çevrimdışı ve reklamsız çalışır.",
            ],
            [
                "iOS",
                "iPhone derlemesi, cihazdan oynanış görüntüleri ve TestFlight daveti bekleniyor.",
            ],
        ],
        "questions": "Oynamadan önce",
        "faq": [
            [
                "Kariyer nasıl ilerliyor?",
                "On dünyada toplam 300 seviye var. 10. seviyeyi tamamladığında Sonsuz, 30. seviyeyi tamamladığında Boss Serisi açılır. Tamamladığın bir seviyeyi yeniden oynayıp üç yıldıza ulaşabilirsin.",
            ],
            [
                "Savaştan sonra neler kalıyor?",
                "Kredilerle silah, destek eklentisi ve kalıcı yükseltme alırsın. XP ile yaptığın seçimler o savaşa özeldir. Kristallerle çekirdeğin, kalkanın ve mermi izlerinin görünümünü değiştirirsin.",
            ],
            [
                "Çevrimdışı oynayabilir miyim?",
                "Evet. Savaş, kariyer ve ekipman sistemleri cihazında çalışır. Market ve demo reklamlar kullanıldığında bağlantı gerekir.",
            ],
            [
                "Market’te neler var?",
                "Altı kristal paketi, iki kozmetik içeren tek seferlik başlangıç paketi ve kalıcı reklam kaldırma ürünü var. Fiyatları platform mağazası sağlar. Geliştirme sürümlerinde gerçek ödeme kapalıdır.",
            ],
            [
                "Reklamlar nerede gösteriliyor?",
                "Android monetizasyon test sürümünde savaş dışı ekranlarda demo banner ve her üç uygun tur bitişinde bir geçiş reklamı gösterilebilir. Tam ekran reklamlar arasında en az iki dakika vardır. Ödüllü reklamı sen seçersin. Reklamları Kaldır ürünü banner ve geçiş reklamlarını kapsar.",
            ],
        ],
        "support": "Destek",
        "privacy": "Gizlilik",
        "press": "Basın materyalleri",
        "credit": "VOLLEYWAKE · 0.9.0 geliştirme sürümü",
        "helphead": "Oyuncu desteği",
        "helplead": "Davetli bir sürüm aldıysan, paketi gönderen kişiye daveti aldığın kanaldan ulaşabilirsin. Yayıncının genel destek adresi lansmandan önce eklenecek.",
        "help": [
            [
                "Kontroller ve ilerleme",
                "İstasyon otomatik ateş eder. Öncelik vermek istediğin gemiye doğru basılı tut veya parmağını o yöne sürükle. Parmağını kaldırınca sıradaki hedefi istasyon seçer. Kredilerini Geliştirme ekranında harcayabilir, yıldız toplamak için haritadan eski seviyelere dönebilirsin.",
            ],
            [
                "Cihaz değiştirirken",
                "Kariyer ilerlemesi ve iki kristal bakiyesi cihazında tutulur. Kalıcı ürünleri aynı mağaza hesabıyla Satın Alımları Geri Yükle üzerinden geri alabilirsin. Uygulama verilerini silmek veya yeniden kurmak, tüketilebilir bakiyeleri silebilir. Alımlar platformlar arasında taşınmaz.",
            ],
            [
                "Bir sorun bildir",
                "Oyun sürümünü, dili, modu ve sorunun hemen öncesindeki adımlarını belirt. Ne gördüğünü ve ne beklediğini yaz. Ekran görüntüsü paylaşırken kişisel bilgileri ve bildirimleri kaldır.",
            ],
        ],
        "template": "Sorun bildirim şablonunu indir",
        "kit": "Basın ve içerik üreticileri",
        "kittext": "VOLLEYWAKE logosunu ve 0.9.0 sürümünden Windows’ta çekilmiş oynanış fragmanını indirebilirsin.",
        "qa": "Görüntüleri geliştirme sürümü olarak belirt. İngilizce ve Türkçe çekimlerde oyunun kendi arayüzü kullanılır.",
        "templatebody": "Oyun sürümü ve paket:\nDil / mod:\nCihaz sınıfı (isteğe bağlı):\nSorunu oluşturma adımları:\nGördüğüm sonuç:\nBeklediğim sonuç:\n",
    },
}


def loc(lang, kind):
    return SITE / ("tr" if lang == "tr" else "") / kind / "index.html"


def link(page, target):
    return Path(os.path.relpath(target, page.parent)).as_posix()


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

    brand = f'<a class="brand" href="{home()}" aria-label="VOLLEYWAKE"><img src="{url(SITE / "media/logo.svg")}" width="205" height="40" alt="VOLLEYWAKE"></a>'
    header = f'<a class="skip" href="#main">{c["skip"]}</a><header class="top"><div class="wrap">{brand}<nav aria-label="Menu"><a href="{home("#trailer")}">{c["nav"][0]}</a><a href="{home("#gallery")}">{c["nav"][1]}</a><a class="optional" href="{url(loc(lang, "support"))}">{c["support"]}</a><span class="languages">{alt("en")}{alt("tr")}</span></nav></div></header>'
    foot = f'<footer class="footer"><div class="wrap"><p>{c["credit"]}</p><nav><a href="{url(loc(lang, "support"))}">{c["support"]}</a><a href="{url(loc(lang, "privacy"))}">{c["privacy"]}</a><a href="{url(loc(lang, "support"))}#press">{c["press"]}</a></nav></div></footer>'
    if kind == "":
        cards = "".join(
            f'<a href="{url(SITE / "media" / lang / f"{i:02}.webp")}"><img loading="lazy" width="648" height="1152" src="{url(SITE / "media" / lang / f"{i:02}.webp")}" alt="{escape(label)}"></a>'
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
        headline = " ".join(f"<span>{escape(line)}</span>" for line in c["top"])
        title = "VOLLEYWAKE · " + c["genre"]
        content = f"""<main id="main"><section class="hero {lang}"><div class="wrap"><p class="eyebrow">{c["genre"]}</p><h1>{headline}</h1><p class="intro">{c["lead"]}</p><div class="actions"><a class="cta" data-play href="#trailer"><i aria-hidden="true" class="play"></i>{c["watch"]}</a><a class="minor" href="#gallery">{c["gallery"]}</a></div></div></section>
<section class="story" id="trailer"><div class="wrap story-grid"><div class="cinema"><video controls playsinline preload="none" width="540" height="960" aria-label="{c["film"]}" poster="{url(SITE / "media" / lang / "poster.webp")}"><source src="{url(SITE / "media" / lang / "trailer.mp4")}" type="video/mp4"><a href="{url(SITE / "media" / lang / "trailer.mp4")}">{c["film"]}</a></video></div><div class="story-copy"><p class="eyebrow">{c["film"]}</p><h2>{c["play"]}</h2><p>{c["about"]}</p><ul class="mechanics">{mechanics}</ul></div></div></section>
<section class="gallery" id="gallery"><div class="wrap"><div class="section-head"><h2>{c["screens"]}</h2><p>{c["gallerydesc"]}</p></div><div class="shots">{cards}</div></div></section>
<section class="release"><div class="wrap release-grid"><h2>{c["status"]}</h2><div class="status">{platforms}</div></div></section>
<section class="faq"><div class="wrap"><h2>{c["questions"]}</h2><div>{questions}</div></div></section></main><dialog class="lightbox" aria-label="{c["screens"]}"><div class="bar"><button type="button">{c["close"]}</button></div><img alt=""></dialog>"""
    elif kind == "privacy":
        title = c["privacy"] + " · VOLLEYWAKE"
        text = (MARKET / "store" / f"policy-{lang}.md").read_text(encoding="utf8")
        content = f'<main class="support" id="main"><div class="wrap"><article>{markdown(text)}</article></div></main>'
    else:
        title = c["helphead"] + " · VOLLEYWAKE"
        blocks = "".join(f"<h2>{a}</h2><p>{b}</p>" for a, b in c["help"])
        content = f'<main class="support" id="main"><div class="wrap"><article><p class="eyebrow">VOLLEYWAKE</p><h1>{c["helphead"]}</h1><p>{c["helplead"]}</p>{blocks}<a download href="feedback.txt">{c["template"]}</a><h2 id="press">{c["kit"]}</h2><p>{c["kittext"]} {c["qa"]}</p><a class="cta" download href="{url(SITE / "media/logo.svg")}">Logo (SVG)</a> <a class="cta" download href="{url(SITE / "media" / lang / "trailer.mp4")}">{c["film"]} (MP4)</a></article></div></main>'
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
        # The capture pipeline owns each locale's runtime gallery and trailer.
        for kind in ("", "support", "privacy"):
            page(lang, kind)


if __name__ == "__main__":
    build()
