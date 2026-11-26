"""Aggregate only observed events. A session is the independent unit for product flags."""
from __future__ import annotations

from collections import Counter, defaultdict
from math import ceil
from statistics import mean, median

from sessions import BOSSES, NATURAL_LOSSES, POWERS, number


def ratio(k, n, samples, sessions):
    return {"num": k, "den": n, "value": k / n if n else None, "n": samples, "sessions": sessions}


def distribution(values, eligible):
    values = sorted(v for v in values if v is not None)
    n = len(values)
    return {"n": n, "eligible": eligible, "mean": mean(values) if n else None,
            "median": median(values) if n else None,
            "p75": values[ceil(n * .75) - 1] if n else None,
            "p90": values[ceil(n * .90) - 1] if n else None}


def hist(values):
    counts = Counter(values)
    return [{"key": k, "count": v, "den": len(values)} for k, v in sorted(counts.items())]


def portion(pairs, criterion):
    # Pairs carry the anonymous session reference strictly for within-report clustering.
    return ratio(sum(bool(criterion(v)) for _, v in pairs), len(pairs), len(pairs), len({s for s, _ in pairs}))


def time_stat(items, field):
    return distribution([getattr(obj, field) / 1000 for obj in items if getattr(obj, field) is not None], len(items))


def paired_ratio(pairs, numerator, denominator):
    values = []
    for ref, r in pairs:
        a, b = number(r.end, numerator, integer=True), number(r.end, denominator, integer=True)
        if a is not None and b is not None and a <= b:
            values.append((ref, a, b))
    return ratio(sum(a for _, a, _ in values), sum(b for _, _, b in values), len(values),
                 len({ref for ref, _, b in values if b > 0}))


def mastery(pairs):
    result = {key: paired_ratio(pairs, a, b) for key, a, b in [
        ("catch", "perfect_catches", "catches"), ("return", "perfect_returns", "salvos"),
        ("miss", "missed_returns", "salvos"), ("overflow_hurt", "overflow_hits", "core_hits"),
        ("overflow_damage", "overflow_damage", "core_damage")]}
    for k in ("perfect_catches", "perfect_returns", "missed_returns", "chains", "overflows"):
        values = [number(r.end, k, integer=True) for _, r in pairs]
        present = [v for v in values if v is not None]
        result[k] = {"total": sum(present) if present else None, "n": len(present), "eligible": len(pairs)}
    return result


def summarize(sessions, targets, source):
    closed = [s for s in sessions if s.closed]
    partial = [s for s in sessions if not s.closed]
    tuts = [(s, s.tutorials[0]) for s in closed if s.tutorials]
    known = [(s.ref, t) for s, t in tuts if t.outcome != "unknown"]
    known_help = [(s.ref, (s.help, t)) for s, t in tuts if s.help != "unknown" and t.outcome != "unknown"]
    ts = [t for _, t in tuts]
    paired = [t for t in ts if t.catch_ms is not None and t.hit_ms is not None]
    first_salvos = [(s.ref, t) for s, t in tuts if t.first_salvo in ("hit", "miss")]
    tut = {"started": len(ts), "completed": sum(t.outcome == "complete" for t in ts),
           "caught": sum(t.catch_ms is not None for t in ts), "returned": sum(t.hit_ms is not None for t in ts),
           "unknown": len(ts) - len(known), "completion": portion(known, lambda t: t.outcome == "complete"),
           "unassisted": portion(known_help, lambda x: x[0] == "unassisted" and x[1].outcome == "complete"),
           "abandon": portion(known, lambda t: t.outcome == "abandon"),
           "paired_times": [time_stat(paired, "catch_ms"), time_stat(paired, "hit_ms")],
           "unassisted_group": portion([(s.ref, t) for s, t in tuts if s.help == "unassisted" and t.outcome != "unknown"], lambda t: t.outcome == "complete"),
           "first_failed": portion(first_salvos, lambda t: t.first_salvo == "miss"),
           "misses_before_hit": distribution([t.missed_before_hit for t in ts], len(ts)),
           "catch_time": time_stat(ts, "catch_ms"), "hit_time": time_stat(ts, "hit_ms")}
    all_runs = [(s.ref, r) for s in closed for r in s.runs.values()]
    ended = [(ref, r) for ref, r in all_runs if r.end is not None]
    resolved = [(ref, r) for ref, r in ended if r.outcome != "unknown"]
    natural = [(ref, r) for ref, r in resolved if r.outcome in ("win", "loss")]
    starts = len(all_runs)
    classified_waves = [(ref, r) for ref, r in resolved if r.final_wave is not None]
    waves = []
    observed_stages = sorted({w for _, r in all_runs for w in r.waves} | {r.final_wave for _, r in classified_waves})
    wave_ids = observed_stages if any(r.mode != "classic" for _, r in all_runs) else list(range(1, 6))
    for wave in wave_ids:
        exposed = [(ref, r) for ref, r in classified_waves if r.final_wave >= wave]
        lost = sum(r.outcome == "loss" and r.final_wave == wave for _, r in exposed)
        quit_rate = portion(exposed, lambda r: r.final_wave == wave and r.outcome == "abandon")
        waves.append({"wave": wave, "reached": len(exposed), "arrival_den": len(classified_waves),
                      "last": sum(r.final_wave == wave for _, r in exposed), "lost": lost,
                      "abandon": quit_rate})
    boss_rows = []
    for name in (*BOSSES, "unknown"):
        entries = [(ref, r) for ref, r in all_runs if (r.final_wave == 5 or 5 in r.waves) and r.boss == name]
        concluded = [(ref, r) for ref, r in entries if r.outcome in ("win", "loss", "abandon")]
        boss_rows.append({"key": name, "encounters": len(entries), "win": portion(concluded, lambda r: r.outcome == "win")})
    if any(r.mode != "classic" for _, r in all_runs):
        boss_rows = []
        for name in (*BOSSES, "unknown"):
            encounters = [(ref, r, w) for ref,r in all_runs for w, detail in r.waves.items() if detail.get("boss") == name]
            resolved_boss = [(ref, (r,w)) for ref,r,w in encounters if r.outcome in ("win","loss","abandon") or w+1 in r.waves]
            boss_rows.append({"key":name,"encounters":len(encounters),"win":portion(resolved_boss,lambda pair: pair[1]+1 in pair[0].waves or pair[0].outcome=="win")})
    first = [(s.ref, s.runs[1]) for s in closed if 1 in s.runs]
    first_known = [(ref, r) for ref, r in first if r.outcome not in ("unknown", "open")]
    first_results = [(s.ref, s) for s in closed if 1 in s.runs and s.runs[1].result_screen]
    second_started = [(s.ref, s) for s in closed if 2 in s.runs]
    second = portion(first_results, lambda s: 2 in s.runs and s.runs[2].retry_from_previous)
    third = portion(second_started, lambda s: 3 in s.runs and s.runs[3].retry_from_previous)
    repeaters = [s for s in closed if any(r.retry_from_previous for r in s.runs.values())]
    totals, changes = [], defaultdict(list)
    for s in repeaters:
        durations = [number(r.end, "seconds") for r in s.runs.values()]
        if all(d is not None for d in durations):
            totals.append(sum(durations))
        first_run = s.runs.get(1)
        later = [r for i, r in s.runs.items() if i > 1 and r.end]
        if first_run and first_run.end:
            for key in ("score", "wave", "seconds"):
                base = number(first_run.end, key)
                vals = [v for r in later if (v := number(r.end, key)) is not None]
                if base is not None and vals:
                    changes[key].append(mean(vals) - base)
    replay = {"first_started": len(first), "first_results": len(first_results), "second_started": len(second_started),
              "first_complete": portion(first_known, lambda r: r.outcome in ("win", "loss")), "second": second, "third": third,
              "per_session": distribution([len(s.runs) for s in closed], len(closed)),
              "distribution": hist([len(s.runs) for s in closed]), "repeat_seconds": distribution(totals, len(repeaters)),
              "change": {k: distribution(changes[k], len(repeaters)) for k in ("score", "wave", "seconds")}}
    powers = []
    offers = [(ref, o) for ref, r in all_runs for o in r.offers if o["tags"]]
    loadouts = [(ref, r) for ref, r in ended if r.loadout_known]
    builds = [(ref, r) for ref, r in natural if r.loadout_known]
    for power in POWERS:
        offered = [(ref, o) for ref, o in offers if power in (t[0] for t in o["tags"])]
        selected = [o for _, o in offered if o["pick"] == power]
        owners = [(ref, r) for ref, r in builds if power in r.powers]
        powers.append({"key": power, "offered": len(offered), "offers_total": len(offers),
                       "select": portion([(ref, o) for ref, o in offered if o["pick"] is not None], lambda o: o["pick"] == power),
                       "decision": distribution([o["dwell"] / 1000 for o in selected if o["dwell"] is not None], len(selected)),
                       "win": portion(owners, lambda r: r.outcome == "win"),
                       "score": distribution([number(r.end, "score") for _, r in owners], len(owners)),
                       "wave": distribution([r.final_wave for _, r in owners], len(owners))})
    combos = hist([" + ".join(k + (" II" if rank == 2 else " I") for k, rank in sorted(r.powers.items())) or "∅"
                   for _, r in loadouts])
    combos.sort(key=lambda row: (-row["count"], row["key"]))
    by_wave = []
    for wave in wave_ids:
        counts = []
        for ref, r in all_runs:
            before = {"perfect_catches": 0, "catches": 0} if wave == 1 else r.waves.get(wave)
            after = r.waves.get(wave + 1) or (r.end if r.final_wave == wave else None)
            a, b, c, d = (number(obj, key, integer=True) for obj, key in [
                (before, "perfect_catches"), (after, "perfect_catches"), (before, "catches"), (after, "catches")])
            if None not in (a, b, c, d) and 0 <= b - a <= d - c:
                counts.append((ref, b - a, d - c))
        by_wave.append(ratio(sum(x for _, x, _ in counts), sum(x for _, _, x in counts), len(counts),
                             len({s for s, _, n in counts if n})))
    reasons = hist([r.end["reason"] for _, r in natural if r.outcome == "loss" and r.end.get("reason") in NATURAL_LOSSES])
    errors = Counter()
    for s in sessions:
        errors.update(s.warnings)
    partial_tuts = [s.tutorials[0] for s in partial if s.tutorials]
    partial_runs = [r for s in partial for r in s.runs.values()]
    partial_observed = {"tutorials": len(partial_tuts), "completed": sum(t.outcome == "complete" for t in partial_tuts),
                        "catch_time": time_stat(partial_tuts, "catch_ms"), "hit_time": time_stat(partial_tuts, "hit_ms"),
                        "natural_results": sum(r.outcome in ("win", "loss") for r in partial_runs),
                        "run_duration": distribution([number(r.end, "seconds") for r in partial_runs], len(partial_runs))}
    report = {"partial_observed": partial_observed, "sessions": len(sessions), "closed": len(closed), "partial": len(partial),
              "partial_runs": sum(len(s.runs) for s in partial), "partial_run_ends": sum(r.end is not None for s in partial for r in s.runs.values()),
              "partial_tutorials": sum(bool(s.tutorials) for s in partial),
              "warnings": {k: v for k, v in errors.items() if v}, "tutorial": tut, "replay": replay,
              "runs": {"started": starts, "ended": len(ended), "finished": len(natural), "unknown": starts - len(resolved),
                       "win": portion(natural, lambda r: r.outcome == "win"), "loss": portion(natural, lambda r: r.outcome == "loss"),
                       "early": portion(resolved, lambda r: r.outcome == "abandon"),
                       "interrupted": sum(r.outcome == "interrupted" for _, r in resolved),
                       "duration": distribution([number(r.end, "seconds") for _, r in all_runs], starts),
                       "catch_time": time_stat([r for _, r in all_runs], "catch_ms"),
                       "hit_time": time_stat([r for _, r in all_runs], "hit_ms"), "waves": waves, "deaths": reasons, "bosses": boss_rows},
              "powers": powers, "combos": combos, "known_loadouts": len(loadouts), "decision": distribution([o["dwell"] / 1000 for _, o in offers if o["dwell"] is not None], len(offers)),
              "economy": {"run_crystals": distribution([number(r.end, "crystals") for _,r in ended], len(ended)),
                          "challenge_clears": hist([r.rules for _,r in natural if r.mode=="challenges" and r.outcome=="win"]),
                          "equipment": hist([r.equipment for _,r in all_runs]), "rules": hist([r.rules for _,r in all_runs])},
              "mastery": mastery(ended), "wave_ids": wave_ids, "wave_precision": by_wave, "retention": {k: None for k in ("D1", "D3", "D7")}}
    goals = [("unassisted_completion", tut["unassisted"]), ("first_catch_seconds", tut["catch_time"]),
             ("first_hit_seconds", tut["hit_time"]), ("first_run_completion", replay["first_complete"]),
             ("second_run", second), ("third_run", third)]
    report["goals"] = [{"key": k, "target": targets[k], "observed": m.get("value", m.get("median")),
                        "n": m.get("sessions", m["n"]), "sample": m} for k, m in goals]
    report["flags"] = hypotheses(report, targets, source)
    return report


def hypotheses(r, cfg, source):
    if source != "human" or r["closed"] < cfg["min_sessions"]:
        return []
    out = []

    def flag(metric, key, text, low=False):
        v = metric["value"]
        if metric["sessions"] >= cfg["min_sessions"] and v is not None and (v < cfg[key] if low else v > cfg[key]):
            out.append({"text": text, "sample": metric, "threshold": cfg[key]})

    tut = r["tutorial"]
    times = tut["paired_times"]
    if all(t["n"] >= cfg["min_sessions"] for t in times) and times[0]["median"] <= cfg["first_catch_seconds"] and times[1]["median"] > cfg["first_hit_seconds"]:
        out.append({"text": "İlk yakalama hedef içinde, ilk isabet daha geç. Öğreticide nişan ve bırakma hareketi gözlemlenebilir.",
                    "times": list(times)})
    flag(tut["unassisted"], "unassisted_completion", "İlk öğreticide hangi adımda yardım gerektiği gözlemlenebilir.", True)
    flag(r["replay"]["first_complete"], "first_run_completion", "İlk turun hangi aşamasında erken çıkıldığı incelenebilir.", True)
    flag(r["replay"]["second"], "second_run", "İlk sonuçtan sonra tur temposu ve yeniden başlama seçeneği incelenebilir.", True)
    flag(r["replay"]["third"], "third_run", "İkinci denemeden sonra oyuncunun yeni bir turda ne beklediği sorulabilir.", True)
    flag(r["mastery"]["miss"], "missed_salvos", "Salvo isabeti düşük. Nişan, bırakma anı ve isabet geri bildirimi gözlemlenebilir.")
    flag(r["mastery"]["overflow_damage"], "overflow_damage", "Çekirdek hasarının önemli bir kısmı kapasiteye sığmayan mermilerden geliyor. Hazne uyarısının fark edilip edilmediği incelenebilir.")
    for w in r["runs"]["waves"]:
        flag(w["abandon"], "wave_abandon", f"{w['wave']}. dalgadaki erken çıkışlar için önceki dalgadan geçiş incelenebilir.")
    for p in r["powers"]:
        flag(p["select"], "rare_power", f"{p['key']} teklifinin açıklaması ve beklenen etkisi katılımcıya sorulabilir.", True)
    return out
