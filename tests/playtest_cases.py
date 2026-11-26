"""Deterministic journal fixtures. The distributable demonstration always carries a synthetic marker."""
import argparse
import csv
import json
from pathlib import Path

HEADER = ("elapsed_ms", "attempt", "event", "detail_json")


def session(index=1, *, source="synthetic", legacy=False, runs=3, catch=3, hit=11, abandon_tutorial=False):
    rows = []
    def add(event, attempt=0, **details):
        rows.append((len(rows) * 1500, attempt, event, details))
    add("session_start", **({"schema": 1} if legacy else {"schema": 2, "session_key": f"{index:032x}", "source": source}))
    add("tutorial_start", seed=42)
    add("first_catch", segment="tutorial", after_ms=catch*1000)
    if not legacy:
        add("first_salvo")
        add("first_salvo_result", outcome="miss")
    if not abandon_tutorial:
        add("first_return_hit", segment="tutorial", after_ms=hit*1000)
    extra = {} if legacy else {"first_salvo": "miss", "missed_before_hit": 1, "salvos": 1 if abandon_tutorial else 2}
    add("tutorial_end" if abandon_tutorial else "tutorial_complete", completed=not abandon_tutorial, **extra)
    for attempt in range(1, runs + 1):
        if attempt > 1:
            add("voluntary_retry", attempt-1)
        add("run_start", attempt, seed=42+attempt)
        add("first_catch", attempt, segment="run", after_ms=4000)
        add("first_return_hit", attempt, segment="run", after_ms=7500)
        if attempt in (1, 2):
            add("power_offer", attempt, offered=["chain_1", "split_1", "nova_1"])
            add("power_pick", attempt, key="chain", rank=1, dwell_ms=2000)
        if attempt == 2:
            add("power_offer", attempt, offered=["chain_2", "split_1", "echo_1"])
            add("power_pick", attempt, key="split", rank=1, dwell_ms=4000)
        wave = [2, 5, 1][(attempt-1)%3]
        boss = "warden" if index % 2 else "architect"
        for w in range(1, wave + 1):
            if not legacy:
                d = {"catches": (w-1)*2, "perfect_catches": w-1}
                if w == 5:
                    d["boss"] = boss
                add("wave_start", attempt, wave=w, **d)
        result, reason = [("lost", "heavy"), ("won", "boss_destroyed"), ("lost", "abandoned")][(attempt-1)%3]
        d = {} if legacy else {"salvos": 8, "hit_salvos": 6, "catches": 10, "chains": 2,
                               "overflows": 3, "overflow_hits": 1, "core_hits": 3, "overflow_damage": 2, "core_damage": 4,
                               "powers": [{"chain": 1}, {"chain": 1, "split": 1}, {}][(attempt-1)%3]}
        if wave == 5 and not legacy:
            d["boss"] = boss
        add("run_end", attempt, result=result, reason=reason, seconds=30*attempt, score=100*attempt,
            wave=wave, perfect_catches=5, perfect_returns=3, missed_returns=2, **d)
    add("session_end", runs)
    return rows


def write(path, rows, *, encoding="utf-8"):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding=encoding, newline="") as handle:
        writer = csv.writer(handle)
        writer.writerow(HEADER)
        writer.writerows((ms, i, key, json.dumps(d, ensure_ascii=False)) for ms, i, key, d in rows)
    return path


def demo(root):
    folder = root / "synthetic"
    write(folder / "SENTETIK-01.csv", session())
    write(folder / "SENTETIK-02.csv", session(2, runs=2, catch=6, hit=18))
    write(folder / "SENTETIK-03.csv", session(3, runs=1, catch=5, hit=20))
    write(folder / "SENTETIK-04.csv", session(4, runs=0, abandon_tutorial=True))
    write(folder / "SENTETIK-yarim.csv", session(5)[:9])


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--demo", required=True, type=Path)
    demo(parser.parse_args().demo)
