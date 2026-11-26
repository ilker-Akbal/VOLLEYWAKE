import json
import sys
import tempfile
import unittest
from pathlib import Path
from playtest_cases import write, session

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools/playtests"))
from analyze import analyze


class PhaseFourAnalytics(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name) / "input"
        self.out = Path(temp.name) / "output"
        self.mode_data = [
            (
                "run_start",
                1,
                {"mode": "classic", "rules": "classic", "equipment": "sentinel"},
            ),
            (
                "run_end",
                1,
                {
                    "wave": 1,
                    "result": "lost",
                    "reason": "heavy",
                    "seconds": 12,
                    "crystals": 4,
                },
            ),
            ("voluntary_retry", 1, {}),
            (
                "run_start",
                2,
                {"mode": "endless", "rules": "endless", "equipment": "accumulator"},
            ),
            ("wave_start", 2, {"wave": 15, "boss": "warden"}),
            ("wave_start", 2, {"wave": 16}),
            (
                "run_end",
                2,
                {
                    "wave": 16,
                    "result": "lost",
                    "reason": "standard",
                    "seconds": 300,
                    "crystals": 36,
                },
            ),
            (
                "run_start",
                3,
                {"mode": "challenges", "rules": "heavy_rain", "equipment": "sentinel"},
            ),
            ("challenge_start", 3, {"id": "heavy_rain"}),
            (
                "challenge_end",
                3,
                {"id": "heavy_rain", "cleared": True, "mastery": True},
            ),
            (
                "run_end",
                3,
                {
                    "wave": 1,
                    "result": "won",
                    "reason": "objective",
                    "seconds": 18,
                    "crystals": 15,
                },
            ),
            (
                "crystal_spend",
                3,
                {"amount": 12, "item": "core_solar", "achievement_crystals": 3},
            ),
            ("session_end", 3, {}),
        ]

    def journal(self, source="unclassified", data=None):
        events = [
            (
                "session_start",
                0,
                {
                    "schema": 2,
                    "source": source,
                    "game_version": "0.4.0",
                    "session_key": "f" * 32,
                },
            )
        ]
        events.extend(data if data is not None else self.mode_data)
        write(
            self.root / "human/unassisted/current.csv",
            [(i * 1000, n, k, d) for i, (k, n, d) in enumerate(events)],
        )

    def test_versions_never_pool_and_mode_pages_are_local(self):
        self.journal()
        write(
            self.root / "human/unassisted/old.csv",
            session(82, source="unclassified", runs=2),
        )
        d, folder = analyze(self.root, self.out)
        self.assertEqual(d["filters"], {"version": "0.4.0", "mode": "classic"})
        self.assertEqual(d["groups"]["all"]["runs"]["started"], 1)
        old = json.loads(
            (folder / "summary-0.3.0-classic.json").read_text(encoding="utf-8")
        )
        self.assertEqual(old["groups"]["all"]["runs"]["started"], 2)
        for option in d["available"]:
            self.assertTrue((folder / option["href"]).is_file())

    def test_endless_sectors_beyond_five(self):
        self.journal()
        d, _ = analyze(self.root, self.out, version="0.4.0", mode="endless")
        g = d["groups"]["all"]
        self.assertEqual(g["runs"]["waves"][-1]["wave"], 16)
        self.assertEqual(g["runs"]["bosses"][0]["win"]["num"], 1)
        self.assertEqual(g["economy"]["run_crystals"]["mean"], 36)
        self.assertEqual(g["economy"]["equipment"][0]["key"], "accumulator")
        self.assertFalse(g["flags"])

    def test_challenge_win_and_hangar_spend_are_attributed(self):
        self.journal()
        d, _ = analyze(self.root, self.out, mode="challenges")
        g = d["groups"]["all"]
        self.assertEqual(g["runs"]["win"]["value"], 1)
        self.assertEqual(g["economy"]["challenge_clears"][0]["key"], "heavy_rain")
        self.assertEqual(
            d["hangar_by_version"]["0.4.0"],
            {"transactions": 1, "crystals": 12, "achievement_crystals": 3},
        )
        self.assertNotIn("Tanınmayan olay atlandı", g["warnings"])

    def test_cross_mode_retry_is_not_a_classic_replay(self):
        self.journal()
        d, _ = analyze(self.root, self.out, mode="classic")
        self.assertEqual(d["groups"]["all"]["replay"]["second"]["num"], 0)
        self.assertEqual(d["groups"]["all"]["replay"]["second"]["den"], 1)

    def test_idle_unknown_and_technical_sources_stay_out_of_human(self):
        self.journal(source="qa", data=[("session_end", 0, {})])
        d, _ = analyze(self.root, self.out)
        self.assertEqual(d["groups"]["all"]["sessions"], 0)
        qa, _ = analyze(self.root, self.out, "qa", mode="unknown")
        self.assertEqual(qa["groups"]["all"]["sessions"], 1)

    def test_invalid_version_and_empty_filter(self):
        self.journal()
        with self.assertRaises(ValueError):
            analyze(self.root, self.out, version="../private")
        d, _ = analyze(self.root, self.out, version="0.3.0", mode="boss_rush")
        self.assertEqual(d["groups"]["all"]["sessions"], 0)
