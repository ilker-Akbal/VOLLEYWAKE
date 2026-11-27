"""Regression checks for the marketing listing limits and iOS guide templates."""

import unittest
from xml.etree import ElementTree

import apple_templates
import check_listing


class StoreChecks(unittest.TestCase):
    def setUp(self):
        self.english = check_listing.read_fields(
            (check_listing.ROOT / "docs/STORE_LISTING_EN.md").read_text(
                encoding="utf-8"
            )
        )

    def test_localized_drafts_and_unpublished_urls(self):
        for lang in ("EN", "TR"):
            path = check_listing.ROOT / f"docs/STORE_LISTING_{lang}.md"
            fields = check_listing.read_fields(path.read_text(encoding="utf-8"))
            errors, pending = check_listing.check(fields)
            self.assertEqual(errors, [])
            self.assertCountEqual(pending, check_listing.URL_FIELDS)

    def test_station_campaign_is_the_public_game(self):
        for lang, slogan, retired in (
            ("en", "BUILD. DEFEND. DOMINATE.", "their ammo"),
            ("tr", "GELİŞTİR. SAVUN. HÜKMET.", "onların mühimmatı"),
        ):
            root = check_listing.ROOT
            fields = check_listing.read_fields(
                (root / f"docs/STORE_LISTING_{lang.upper()}.md").read_text(
                    encoding="utf8"
                )
            )
            site = root / "marketing/website"
            homepage = (site / ("tr" if lang == "tr" else "") / "index.html").read_text(
                encoding="utf8"
            )
            published = [
                fields["google.description"],
                fields["apple.description"],
                homepage,
            ]
            for value in published:
                self.assertNotIn(retired, value.lower())
                self.assertIn("hold" if lang == "en" else "basılı tut", value.lower())
                self.assertNotIn("fires automatically" if lang == "en" else "otomatik ateş", value.lower())
                self.assertIn("300", value)
            self.assertIn(slogan, fields["google.description"])
            self.assertIn(slogan, fields["apple.description"])
            self.assertIn(
                slogan,
                (root / f"marketing/presskit/README-{lang.upper()}.md").read_text(
                    encoding="utf8"
                ),
            )
            self.assertTrue(
                all("<span>" + word + "</span>" in homepage for word in slogan.split())
            )

    def test_turkish_keyword_byte_limit(self):
        fields = dict(self.english, **{"apple.keywords": "ş" * 50})
        self.assertEqual(check_listing.check(fields)[0], [])
        fields["apple.keywords"] += "ç"
        self.assertIn("apple.keywords exceeds 100", check_listing.check(fields)[0])

    def test_length_beyond_cap_missing_and_duplicate_fields(self):
        fields = dict(self.english, **{"google.short": "a" * 81})
        self.assertIn("google.short exceeds 80", check_listing.check(fields)[0])
        del fields["google.name"]
        self.assertTrue(any("schema" in e for e in check_listing.check(fields)[0]))
        path = check_listing.ROOT / "docs/STORE_LISTING_EN.md"
        with self.assertRaises(ValueError):
            check_listing.read_fields(path.read_text(encoding="utf-8") * 2)

    def test_release_check_requires_contact_urls(self):
        errors, _ = check_listing.check(self.english, ready=True)
        self.assertEqual(len(errors), 2)
        fields = dict(self.english)
        for name in check_listing.URL_FIELDS:
            fields[name] = "offline page only"
        self.assertEqual(len(check_listing.check(fields, ready=True)[0]), 2)

    def test_all_device_guides_match_reproducible_svg(self):
        for slug, label, width, height in apple_templates.DEVICES:
            path = apple_templates.OUT / f"{slug}-{width}x{height}.svg"
            source = path.read_text(encoding="utf-8")
            self.assertEqual(source, apple_templates.template(label, width, height))
            doc = ElementTree.fromstring(source)
            self.assertEqual(doc.get("viewBox"), f"0 0 {width} {height}")
            self.assertIsNotNone(doc.find(".//*[@id='production-guides']"))
            self.assertIsNotNone(doc.find(".//*[@id='capture-slot']"))
            self.assertEqual(doc.findall(".//{*}image"), [])


if __name__ == "__main__":
    unittest.main()
