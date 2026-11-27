"""Read the Godot journal without assigning identity or provenance from a seed."""
from __future__ import annotations

import csv
import hashlib
import io
import json
import math
import re
from collections import Counter
from dataclasses import dataclass, field
from pathlib import Path

COLUMNS = ("elapsed_ms", "attempt", "event", "detail_json")
POWERS = ("ricochet", "split", "fusion", "overcharge", "chain", "echo", "nova", "capacitor")
BOSSES = ("warden", "architect")
NATURAL_LOSSES = ("standard", "heavy", "prism", "pulse", "timeout", "breach")
FAMILIES = ("campaign","classic", "endless", "boss_rush", "challenges", "unknown")
TRIALS = ("heavy_rain","small_pocket","precision_trial","prism_storm","chain_master","last_stand","fusion_lab","architect_protocol")
SOURCES = ("human", "qa", "synthetic", "unclassified")
HELP = ("unassisted", "assisted", "unknown")
KNOWN = set("""session_start session_end tutorial_start tutorial_complete tutorial_end first_catch
first_return_hit first_salvo first_salvo_result run_start run_end wave_start power_offer power_pick
voluntary_retry background foreground engine_frames crystal_spend content_unlock achievement challenge_start challenge_end""".split())


def number(obj, key, maximum=None, integer=False):
    value = (obj or {}).get(key)
    if type(value) not in (int, float) or not 0 <= value <= 2**53 or not math.isfinite(value):
        return None
    if integer and not float(value).is_integer():
        return None
    if maximum is not None and value > maximum:
        return None
    return int(value) if integer else value


def positive(obj, key, maximum):
    value = number(obj, key, maximum, integer=True)
    return value if value else None


def power_tag(text):
    if isinstance(text, str):
        key, _, level = text.rpartition("_")
        if key in POWERS and level in ("1", "2"):
            return key, int(level)
    return None


@dataclass
class Tutorial:
    outcome: str = "unknown"
    catch_ms: float | None = None
    hit_ms: float | None = None
    first_salvo: str | None = None
    missed_before_hit: int | None = None


@dataclass
class Run:
    attempt: int
    end: dict | None = None
    catch_ms: float | None = None
    hit_ms: float | None = None
    offers: list = field(default_factory=list)
    powers: dict = field(default_factory=dict)
    waves: dict = field(default_factory=dict)
    frames: list = field(default_factory=list)
    retry_from_previous: bool = False
    loadout_known: bool = True
    mode: str = "classic"
    rules: str = "classic"
    equipment: str = "unknown"

    @property
    def outcome(self):
        if self.end is None:
            return "open"
        result, reason = self.end.get("result"), self.end.get("reason")
        if result == "won" and (reason == "boss_destroyed" or self.mode in ("classic","campaign","challenges") and reason == "objective"):
            return "win"
        if result == "lost" and reason in NATURAL_LOSSES:
            return "loss"
        if result == "lost" and reason == "abandoned":
            return "abandon"
        if result == "interrupted":
            return "interrupted"
        return "unknown"

    @property
    def result_screen(self):
        return self.end is not None and self.end.get("result") in ("won", "lost")

    @property
    def final_wave(self):
        return positive(self.end, "wave", 1000000 if self.mode == "endless" else 5)

    @property
    def boss(self):
        value = (self.end or {}).get("boss") or self.waves.get(5, {}).get("boss")
        return value if value in BOSSES else "unknown"


@dataclass
class Session:
    ref: str
    schema: int
    source: str
    help: str
    closed: bool = False
    tutorials: list[Tutorial] = field(default_factory=list)
    runs: dict[int, Run] = field(default_factory=dict)
    warnings: Counter = field(default_factory=Counter)
    version: str = "0.3.0"
    purchases: list = field(default_factory=list)
    purchase_bonuses: int = 0


@dataclass
class InputFile:
    ref: str
    rows: list
    source: str
    help: str
    key: str


def provenance(path, root, meta):
    # Only an explicit collection folder confirms human origin.
    parts = {s.casefold() for s in (*path.relative_to(root).parts[:-1], root.name)}
    if root.name.casefold() in HELP and root.parent.name.casefold() == "human":
        parts.add("human")
    name = path.name.casefold()
    auto = meta.get("source")
    flags = set()
    if auto in ("qa", "synthetic"):
        flags.add(auto)
    if "qa" in parts or name.startswith(("qa-", "android-automated-", "automated-")):
        flags.add("qa")
    if parts & {"synthetic", "sentetik"} or name.startswith(("synthetic-", "sentetik-")):
        flags.add("synthetic")
    if "human" in parts:
        flags.add("human")
    assistance = parts.intersection(HELP)
    if "synthetic" in flags:
        return "synthetic", "unknown"
    if "qa" in flags:
        return "qa", "unknown"
    return ("human" if "human" in flags else "unclassified",
            next(iter(assistance)) if len(assistance) == 1 else "unknown")


def read_file(path, root, ref, data):
    encoding = "utf-16" if data.startswith((b"\xff\xfe", b"\xfe\xff")) else "utf-8-sig"
    reader = csv.reader(io.StringIO(data.decode(encoding), newline=""), strict=True)
    header = next(reader, [])
    if len(set(header)) != len(header) or not set(COLUMNS) <= set(header):
        raise ValueError("CSV başlığı eksik veya yinelenmiş")
    indexes = [header.index(c) for c in COLUMNS]
    rows, prior = [], -1
    for row in reader:
        if not row:
            continue
        if len(row) != len(header):
            raise ValueError(f"satır {reader.line_num} sütun sayısı")
        raw_ms, raw_attempt, key, raw_detail = [row[i] for i in indexes]
        if not raw_ms.isdecimal() or not raw_attempt.isdecimal() or not key.strip():
            raise ValueError(f"satır {reader.line_num} olay veya zaman alanı")
        ms, attempt = int(raw_ms), int(raw_attempt)
        if ms > 2**53 or attempt > 2**31:
            raise ValueError(f"satır {reader.line_num} sayısal alan sınır dışında")
        if ms < prior:
            raise ValueError(f"satır {reader.line_num} geriye giden zaman")
        prior = ms
        try:
            detail = json.loads(raw_detail, parse_constant=lambda _: (_ for _ in ()).throw(ValueError()))
        except (ValueError, RecursionError):
            raise ValueError(f"satır {reader.line_num} geçersiz JSON") from None
        if not isinstance(detail, dict):
            raise ValueError(f"satır {reader.line_num} JSON nesnesi eksik")
        rows.append((ms, attempt, key, detail))
    if not rows or rows[0][2] != "session_start" or sum(r[2] == "session_start" for r in rows) != 1:
        raise ValueError("tek bir oturum başlangıcı bulunamadı")
    if any(r[2] == "session_end" for r in rows[:-1]):
        raise ValueError("oturum sonundan sonra olay var")
    meta = rows[0][3]
    if type(meta.get("schema", 1)) is not int or meta.get("schema", 1) not in (1, 2, 3):
        raise ValueError("desteklenmeyen şema sürümü")
    token = meta.get("session_key", "")
    if not isinstance(token, str) or not re.fullmatch(r"[0-9a-f]{32}", token):
        token = ""
    canonical = json.dumps(rows, sort_keys=True, separators=(",", ":"), ensure_ascii=True).encode()
    key = "key/" + token if token else "hash/" + hashlib.sha256(canonical).hexdigest()
    source, help_type = provenance(path, root, meta)
    return InputFile(ref, rows, source, help_type, key)


def assemble(file, source, help_type):
    s = Session(file.ref, file.rows[0][3].get("schema", 1), source, help_type)
    version = file.rows[0][3].get("game_version", "legacy-v1" if s.schema == 1 else "0.3.0")
    s.version = version if isinstance(version, str) and (re.fullmatch(r"[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}", version) or version == "legacy-v1") else "unknown"
    if s.schema == 3:
        active = None
        for _, attempt, event, detail in file.rows[1:]:
            if event == "run_start":
                mode = detail.get("mode")
                active = Run(attempt, mode=mode if mode in FAMILIES else "unknown")
                s.runs[attempt] = active
            elif event == "session_end":
                s.closed = True
            elif active and active.attempt == attempt:
                if event == "run_end":
                    active.end = detail
                    active = None
                elif event == "power_offer":
                    active.offers.append({"items":detail.get("offered",[])})
                elif event == "engine_frames" and positive(detail,"count",600):
                    active.frames.append(detail)
        return s
    tutorial, run, retry = None, None, None
    for _, attempt, key, d in file.rows[1:]:
        if key not in KNOWN:
            s.warnings["Tanınmayan olay atlandı"] += 1
            continue
        if key == "tutorial_start":
            if tutorial is not None:
                s.warnings["Önceki öğretici sonucu eksik"] += 1
            tutorial = Tutorial()
            s.tutorials.append(tutorial)
            retry = None
        elif key in ("tutorial_complete", "tutorial_end"):
            if tutorial is None:
                s.warnings["Başlangıcı bulunmayan öğretici sonucu"] += 1
                continue
            if key == "tutorial_complete" or d.get("completed") is True:
                tutorial.outcome = "complete"
            elif d.get("completed") is False:
                tutorial.outcome = "abandon"
            tutorial.missed_before_hit = number(d, "missed_before_hit", integer=True)
            if d.get("first_salvo") in ("hit", "miss", "pending", "unobserved"):
                tutorial.first_salvo = d["first_salvo"]
            tutorial = None
        elif key in ("first_salvo", "first_salvo_result"):
            if tutorial is not None:
                if key == "first_salvo":
                    tutorial.first_salvo = "pending"
                elif d.get("outcome") in ("hit", "miss"):
                    tutorial.first_salvo = d["outcome"]
        elif key == "run_start":
            if attempt <= 0 or attempt in s.runs:
                s.warnings["Geçersiz veya ikinci tur başlangıcı"] += 1
                continue
            if attempt != len(s.runs) + 1:
                s.warnings["Tur sırası eksik"] += 1
            if tutorial is not None:
                s.warnings["Öğretici sonucu eksik"] += 1
                tutorial = None
            mode = d.get("mode", "classic" if s.version in ("0.3.0", "legacy-v1") else "unknown")
            mode = mode if mode in FAMILIES else "unknown"
            rules = d.get("rules", mode)
            prev = s.runs.get(attempt-1)
            same = prev is not None and prev.mode == mode and prev.rules == rules
            run = Run(attempt, retry_from_previous=retry == attempt - 1 and same)
            run.mode = mode
            run.rules = rules if rules in (*FAMILIES, *TRIALS) else "unknown"
            run.equipment = d.get("equipment") if d.get("equipment") in ("sentinel","titan","phantom","accumulator") else "unknown"
            s.runs[attempt] = run
            retry = None
        elif key == "voluntary_retry":
            if attempt in s.runs and s.runs[attempt].result_screen:
                retry = attempt
            else:
                s.warnings["Sonuçla eşleşmeyen tekrar isteği"] += 1
        elif key == "crystal_spend":
            cost = number(d, "amount", integer=True)
            if cost is not None:
                s.purchases.append(cost)
                s.purchase_bonuses += number(d, "achievement_crystals", integer=True) or 0
        elif key == "session_end":
            s.closed = True
        elif key in ("first_catch", "first_return_hit"):
            target = tutorial if d.get("segment") == "tutorial" else run if d.get("segment") == "run" and run and run.attempt == attempt and run.end is None else None
            value = number(d, "after_ms")
            attr = "catch_ms" if key == "first_catch" else "hit_ms"
            if target is None or value is None or getattr(target, attr) is not None:
                s.warnings["Eşleşmeyen veya geçersiz ilk eylem"] += 1
            else:
                setattr(target, attr, value)
        elif key in ("run_end", "wave_start", "power_offer", "power_pick", "engine_frames"):
            if run is None or run.attempt != attempt or run.end is not None:
                s.warnings["Başlangıcıyla eşleşmeyen tur olayı"] += 1
                continue
            if key == "run_end":
                run.end = d
                if "powers" in d:
                    snapshot = d["powers"]
                    if isinstance(snapshot, dict) and all(k in POWERS and positive(snapshot, k, 2) for k in snapshot):
                        if snapshot != run.powers:
                            s.warnings["Son donanım ile seçim günlüğü farklı"] += 1
                        run.powers = dict(snapshot)
                        run.loadout_known = True
                    else:
                        run.loadout_known = False
                        s.warnings["Geçersiz son güç kademeleri"] += 1
                for a, b in (("perfect_catches", "catches"), ("perfect_returns", "salvos"), ("missed_returns", "salvos"),
                             ("overflow_hits", "core_hits"), ("overflow_damage", "core_damage")):
                    if a in d and b in d and (number(d, a, integer=True) is None or number(d, b, integer=True) is None or d[a] > d[b]):
                        s.warnings["Geçersiz sayaç veya payda"] += 1
                if run.outcome == "unknown" or run.final_wave is None or number(d, "seconds") is None:
                    s.warnings["Eksik veya tanınmayan tur sonucu alanı"] += 1
            elif key == "wave_start":
                wave = positive(d, "wave", 1000000 if run.mode == "endless" else 5)
                if wave and wave not in run.waves:
                    run.waves[wave] = d
                else:
                    s.warnings["Geçersiz dalga başlangıcı"] += 1
            elif key == "power_offer":
                tags = [power_tag(t) for t in d["offered"]] if isinstance(d.get("offered"), list) else []
                if not tags or None in tags or len({t[0] for t in tags}) != len(tags):
                    s.warnings["Geçersiz güç teklifi"] += 1
                    run.loadout_known = False
                    run.offers.append({"tags": [], "pick": None, "dwell": None})
                else:
                    run.offers.append({"tags": tags, "pick": None, "dwell": None})
            elif key == "power_pick":
                chosen = (d.get("key"), positive(d, "rank", 2))
                offer = run.offers[-1] if run.offers else None
                if not offer or chosen not in offer["tags"] or offer["pick"] is not None:
                    s.warnings["Teklif ile eşleşmeyen seçim"] += 1
                    run.loadout_known = False
                else:
                    offer["pick"] = chosen[0]
                    offer["dwell"] = number(d, "dwell_ms")
                    if run.powers.get(chosen[0], 0) + 1 != chosen[1]:
                        run.loadout_known = False
                        s.warnings["Güç kademesinde eksik seçim"] += 1
                    run.powers[chosen[0]] = chosen[1]
            elif key == "engine_frames":
                if positive(d, "count", 600) and number(d, "sum_us") and number(d, "p95_us") and number(d, "max_us"):
                    run.frames.append(d)
                else:
                    s.warnings["Geçersiz kare ölçüm bloğu"] += 1
    if s.closed:
        s.warnings["Sonu eksik tur"] += sum(r.end is None for r in s.runs.values())
        s.warnings["Sonu eksik öğretici"] += sum(t.outcome == "unknown" for t in s.tutorials)
    for r in s.runs.values():
        if any(o["pick"] is None for o in r.offers) and r.outcome in ("win", "loss"):
            if not isinstance((r.end or {}).get("powers"), dict):
                r.loadout_known = False
            s.warnings["Seçimi kaydedilmemiş teklif"] += 1
    return s


def collect(root):
    paths = sorted(root.rglob("*.csv"), key=lambda p: str(p).casefold())
    groups, sessions, rejected, duplicates, notes = {}, [], [], 0, []
    for index, path in enumerate(paths, 1):
        ref = f"CSV {index:03d}"
        try:
            raw = path.read_bytes()
        except OSError:
            rejected.append({"file": ref, "issue": "dosya okunamadı"})
            continue
        try:
            entry = read_file(path, root, ref, raw)
        except (ValueError, csv.Error, RecursionError) as exc:
            message = str(exc) if type(exc) is ValueError else "CSV veya karakter kodlaması bozuk"
            newline = b"\n\x00" if raw.startswith(b"\xff\xfe") else b"\x00\n" if raw.startswith(b"\xfe\xff") else b"\n"
            prefix, sep, tail = raw.rpartition(newline)
            # A process may die during its final write. Salvage only a valid, still-open
            # prefix. A corrupt interior line or bytes appended to a closed file fail.
            try:
                if not sep or not tail:
                    raise ValueError()
                entry = read_file(path, root, ref, prefix + sep)
                if entry.rows[-1][2] == "session_end":
                    raise ValueError()
            except (ValueError, csv.Error, RecursionError):
                rejected.append({"file": ref, "issue": message})
                continue
            notes.append({"file": ref, "issue": "Son satır bozuk veya kesik. Sağlam kısım yarım oturum olarak okundu."})
        groups.setdefault(entry.key, []).append(entry)
    for copies in groups.values():
        longest = max(copies, key=lambda f: len(f.rows))
        if any(f.rows != longest.rows[:len(f.rows)] for f in copies):
            rejected.extend({"file": f.ref, "issue": "aynı oturum anahtarıyla çelişen kayıt"} for f in copies)
            continue
        duplicates += len(copies) - 1
        sources = {f.source for f in copies}
        source = next((k for k in ("synthetic", "qa", "human") if k in sources), "unclassified")
        helps = {f.help for f in copies if f.help != "unknown"}
        help_type = next(iter(helps)) if len(helps) == 1 else "unknown"
        if len(helps) > 1 or len(sources - {"unclassified"}) > 1:
            notes.append({"file": longest.ref, "issue": "kopyalarda çelişen sınıf etiketleri"})
        sessions.append(assemble(longest, source, help_type))
    quality = {"files": len(paths), "unique": len(sessions), "duplicates": duplicates, "rejected": rejected,
               "notes": notes, "sources": {k: sum(s.source == k for s in sessions) for k in SOURCES}}
    return sessions, quality
