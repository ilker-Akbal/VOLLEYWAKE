"""Run with python -m unittest discover -s tests. Human classifications here exist only in a temporary test directory."""
import json
from pathlib import Path
import sys
import tempfile
import unittest

from playtest_cases import session, write

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/playtests"))
from analyze import analyze, targets
from metrics import summarize
from sessions import collect


class AnalysisTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name) / "input"
        self.root.mkdir()
        self.out = Path(tmp.name) / "reports"

    def fixture(self, name="human/unassisted/a.csv", index=1, **kw):
        return write(self.root/name, session(index, source="unclassified", **kw))

    def group(self, source="human"):
        sessions, _ = collect(self.root)
        return summarize([s for s in sessions if s.source == source], targets(), source)

    def test_empty_and_zero_denominators(self):
        data, folder = analyze(self.root, self.out)
        g = data["groups"]["all"]
        self.assertEqual(g["sessions"], 0)
        self.assertIsNone(g["replay"]["second"]["value"])
        self.assertIsNone(g["tutorial"]["catch_time"]["p90"])
        page = (folder/"report.html").read_text(encoding="utf-8")
        self.assertIn("Henüz gerçek oyuncu oturumu yok", page)
        self.assertIn("D1, D3 ve D7", page)
        self.assertIn("data:font/ttf;base64,", page)
        self.assertNotIn("<script src", page)
        self.assertEqual(json.loads((folder/"summary.json").read_text(encoding="utf-8")), data)

    def test_tutorial_and_replay_denominators(self):
        self.fixture()
        self.fixture("human/assisted/b.csv", 2, runs=1, abandon_tutorial=True)
        g = self.group()
        self.assertEqual(g["tutorial"]["completion"]["value"], .5)
        self.assertEqual(g["tutorial"]["unassisted"]["value"], .5)
        self.assertEqual(g["tutorial"]["unassisted_group"]["value"], 1)
        self.assertEqual(g["tutorial"]["hit_time"]["n"], 1)
        self.assertEqual(g["tutorial"]["hit_time"]["eligible"], 2)
        self.assertEqual(g["tutorial"]["first_failed"]["value"], 1)
        self.assertEqual(g["replay"]["second"]["value"], .5)
        self.assertEqual(g["replay"]["third"]["value"], 1)
        self.assertEqual(g["replay"]["repeat_seconds"]["median"], 180)
        self.assertEqual(g["replay"]["change"]["score"]["mean"], 150)
        self.assertEqual(g["replay"]["distribution"][0], {"key": 1, "count": 1, "den": 2})

    def test_native_results_waves_boss_death_early_quit(self):
        self.fixture()
        r = self.group()["runs"]
        self.assertEqual((r["started"], r["ended"], r["finished"]), (3, 3, 2))
        self.assertEqual((r["win"]["den"], r["win"]["num"], r["early"]["num"]), (2, 1, 1))
        self.assertEqual(r["deaths"], [{"key": "heavy", "count": 1, "den": 1}])
        self.assertEqual(r["waves"][1]["lost"], 1)
        self.assertEqual(r["bosses"][0]["win"]["value"], 1)

    def test_multiple_picks_time_combo_and_mastery(self):
        self.fixture()
        g = self.group()
        powers = {p["key"]: p for p in g["powers"]}
        self.assertEqual(powers["chain"]["select"]["num"], 2)
        self.assertEqual(powers["chain"]["select"]["den"], 3)
        self.assertEqual(powers["chain"]["win"]["value"], .5)
        self.assertEqual(powers["chain"]["score"]["mean"], 150)
        self.assertEqual(powers["split"]["decision"]["mean"], 4)
        self.assertIn("chain I + split I", [c["key"] for c in g["combos"]])
        self.assertEqual(g["mastery"]["catch"]["value"], .5)
        self.assertEqual(g["mastery"]["return"]["value"], 3/8)
        self.assertEqual(g["mastery"]["miss"]["value"], .25)
        self.assertEqual(g["mastery"]["overflow_damage"]["value"], .5)
        self.assertEqual(g["mastery"]["chains"]["total"], 6)
        self.assertEqual(g["wave_precision"][1]["value"], .5)

    def test_legacy_csv_duplicate_and_unknown_mastery_denominator(self):
        rows = session(99, legacy=True)
        write(self.root/"human/assisted/a.csv", rows)
        write(self.root/"human/assisted/copy.csv", rows, encoding="utf-16")
        g = self.group()
        self.assertEqual(collect(self.root)[1]["duplicates"], 1)
        self.assertEqual(g["sessions"], 1)
        self.assertIsNone(g["mastery"]["catch"]["value"])
        self.assertEqual(g["mastery"]["missed_returns"]["total"], 6)
        self.assertIsNone(g["tutorial"]["first_failed"]["value"])
        self.assertEqual(g["runs"]["bosses"][-1]["encounters"], 1)

    def test_unknown_and_incomplete_real(self):
        rows = session(source="unclassified")
        write(self.root/"human/unknown/incomplete.csv", [rows[0], rows[1], (3800,0,"future_event",{"notes":"TEST_PRIVATE"}),
              (4000,1,"run_start",{}), (5000,1,"run_end",{}), (6000,1,"session_end",{})])
        g = self.group()
        self.assertEqual(g["runs"]["unknown"], 1)
        self.assertIsNone(g["tutorial"]["completion"]["value"])
        self.assertEqual(g["warnings"]["Tanınmayan olay atlandı"], 1)
        data, folder = analyze(self.root, self.out)
        self.assertNotIn("TEST_PRIVATE", (folder/"report.html").read_text(encoding="utf-8"))
        self.assertIsNone(data["groups"]["unknown"]["goals"][0]["observed"])

    def test_partial_prefix_and_conflicts(self):
        rows = session(source="unclassified")
        write(self.root/"human/unassisted/partial.csv", rows[:11])
        self.assertEqual(self.group()["partial_runs"], 1)
        self.assertEqual(self.group()["runs"]["started"], 0)
        write(self.root/"human/unassisted/full.csv", rows)
        self.assertEqual(self.group()["closed"], 1)
        self.assertEqual(collect(self.root)[1]["duplicates"], 1)
        bad = rows.copy()
        bad[1] = (1500,0,"tutorial_start",{"seed":99})
        write(self.root/"human/unassisted/conflict.csv", bad)
        self.assertEqual(len(collect(self.root)[1]["rejected"]), 3)
        self.assertEqual(self.group()["sessions"], 0)

    def test_distinct_devices_same_filename_and_mixed_labels(self):
        self.fixture("human/assisted/session-0001.csv")
        self.fixture("human/unassisted/session-0001.csv", 2)
        self.fixture("human/unknown/missing-help.csv", 3)
        write(self.root/"human/unassisted/hidden-qa.csv", session(4, source="qa"))
        write(self.root/"human/unassisted/hidden-synthetic.csv", session(5))
        self.fixture("session-0001.csv", 6)
        data, _ = analyze(self.root, self.out)
        self.assertEqual(data["quality"]["sources"], {"human":3,"qa":1,"synthetic":1,"unclassified":1})
        self.assertEqual([data["groups"][k]["sessions"] for k in ("assisted","unassisted","unknown")], [1,1,1])
        self.assertEqual(collect(self.root/"human")[1]["sources"]["human"], 3)

    def test_unresolved_second_does_not_remove_third_opportunity(self):
        rows = session(source="unclassified", runs=2)
        rows = [row for row in rows if not (row[1]==2 and row[2]=="run_end")]
        write(self.root/"human/unknown/t.csv", rows)
        r = self.group()["replay"]
        self.assertEqual(r["third"]["den"], 1)
        self.assertEqual(r["third"]["num"], 0)
        self.assertIsNone(r["repeat_seconds"]["mean"])
        rows = [row for row in rows if row[2] != "voluntary_retry"]
        write(self.root/"human/unknown/t.csv", rows)
        self.assertEqual(self.group()["replay"]["second"]["num"], 0)

    def test_corrupt_csv_header_json_time_and_encoding(self):
        for i, content in enumerate([b"", b"elapsed_ms,attempt,event\n1,1,test\n", b"\xff\x91", b"elapsed_ms,attempt,event,detail_json\n0,0,session_start,xx\n",
                b'elapsed_ms,attempt,event,detail_json\n0,0,session_start,"never closed',
                b"elapsed_ms,attempt,event,detail_json\n9,0,session_start,{}\n1,0,session_end,{}\n"]):
            (self.root/f"broken{i}.csv").write_bytes(content)
        self.fixture()
        data, _ = analyze(self.root, self.out)
        self.assertEqual(len(data["quality"]["rejected"]), 6)
        self.assertEqual(data["groups"]["all"]["closed"], 1)

    def test_torn_last_write_is_separate_from_interior_corruption(self):
        path = write(self.root/"human/unknown/torn.csv", session(source="unclassified")[:8])
        with path.open("ab") as handle:
            handle.write(b'21000,1,first_catch,"{')
        g = self.group()
        self.assertEqual(g["partial"], 1)
        self.assertEqual(g["partial_observed"]["completed"], 1)
        self.assertEqual(g["partial_observed"]["hit_time"]["median"], 11)
        self.assertEqual(g["runs"]["started"], 0)
        self.assertEqual(len(collect(self.root)[1]["notes"]), 1)
        with path.open("ab") as handle:
            handle.write(b'\n30000,1,session_end,{}\n')
        self.assertEqual(len(collect(self.root)[1]["rejected"]), 1)

    def test_time_quantiles_and_same_tutorial_timing_hypothesis(self):
        self.fixture(catch=2, hit=4)
        self.fixture("human/unassisted/b.csv", 2, catch=7, hit=11)
        self.fixture("human/unassisted/c.csv", 3, catch=9, hit=12)
        self.fixture("human/unassisted/d.csv", 4, catch=10, hit=50)
        times = self.group()["tutorial"]["catch_time"]
        self.assertEqual((times["mean"],times["median"],times["p75"],times["p90"]),(7,8,9,10))
        self.assertEqual(self.group()["tutorial"]["paired_times"][0]["n"],4)

    def test_counter_and_unmatched_offer(self):
        rows = session(source="unclassified", runs=1)
        for _,_,key,d in rows:
            if key == "run_end":
                d["catches"] = 10**330
                d["missed_returns"] = 99
            if key == "power_pick":
                d["key"] = "echo"
        write(self.root/"human/assisted/t.csv", rows)
        g = self.group()
        self.assertIsNone(g["mastery"]["catch"]["value"])
        self.assertIsNone(g["mastery"]["miss"]["value"])
        self.assertEqual(g["warnings"]["Geçersiz sayaç veya payda"], 2)
        self.assertEqual(g["warnings"]["Teklif ile eşleşmeyen seçim"], 1)
        chain = next(p for p in g["powers"] if p["key"]=="chain")
        self.assertEqual((chain["offered"],chain["select"]["den"]),(1,0))

    def test_retention_and_decisions_require_independent_real_sessions(self):
        for i in range(1,21):
            self.fixture(f"human/unassisted/fixture-{i}.csv", i, runs=1, catch=4, hit=20)
        g = self.group()
        self.assertTrue(any("nişan" in f["text"] for f in g["flags"]))
        self.assertEqual(g["retention"], {"D1":None,"D3":None,"D7":None})
        sessions, _ = collect(self.root)
        self.assertFalse(summarize(sessions[:-1], targets(), "human")["flags"])
        self.assertFalse(summarize(sessions, targets(), "synthetic")["flags"])
        self.assertFalse(summarize(sessions, targets(), "qa")["flags"])

    def test_config_files_and_split_report_outputs(self):
        cfg = self.root/"override.json"
        cfg.write_text('{"second_run":0.55}', encoding="utf-8")
        self.assertEqual(targets(cfg)["second_run"], .55)
        cfg.write_text('{"second_run":1.5}', encoding="utf-8")
        with self.assertRaises(ValueError):
            targets(cfg)
        write(self.root/"human/unassisted/s.csv", session())
        human, folder = analyze(self.root,self.out)
        other, example = analyze(self.root,self.out,"synthetic")
        self.assertNotEqual(folder, example)
        self.assertEqual((human["groups"]["all"]["sessions"],other["groups"]["all"]["sessions"]), (0,1))

    def test_conflicting_help_and_legacy_qa_copy(self):
        rows = session(legacy=True)
        write(self.root/"human/assisted/a.csv",rows)
        write(self.root/"human/unassisted/b.csv",rows)
        self.assertEqual(collect(self.root)[0][0].help, "unknown")
        write(self.root/"android-automated-session.csv", rows)
        self.assertEqual(collect(self.root)[0][0].source, "qa")
