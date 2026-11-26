import argparse
from dataclasses import replace
import re
import json
import math
import os
import sys
import tempfile
from pathlib import Path

from sessions import FAMILIES, SOURCES, collect
from metrics import summarize
from report import render

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]


def targets(path=None):
    settings = json.loads((HERE / "targets.json").read_text(encoding="utf-8"))
    if path:
        change = json.loads(Path(path).read_text(encoding="utf-8-sig"))
        if not isinstance(change, dict) or set(change) - settings.keys():
            raise ValueError("Hedef dosyasında tanınmayan alan.")
        settings.update(change)
    for key, val in settings.items():
        if type(val) not in (int, float) or not 0 <= val <= 2**53 or not math.isfinite(val):
            raise ValueError("Geçersiz ürün hedefi: " + key)
        if key == "min_sessions" and (type(val) is not int or val < 1):
            raise ValueError("min_sessions pozitif tam sayı olmalı.")
        if key != "min_sessions" and not key.endswith("_seconds") and val > 1:
            raise ValueError("Oranlar 0–1 aralığında olmalı: " + key)
    return settings


def atomic(path, value):
    with tempfile.NamedTemporaryFile(dir=path.parent, prefix=".analysis-", delete=False) as tmp:
        temp = Path(tmp.name)
        try:
            tmp.write(value.encode("utf-8"))
            tmp.close()
            os.replace(temp, path)
        finally:
            if temp.exists():
                temp.unlink()


def subset(sessions, version, mode):
    result = []
    for s in sessions:
        if s.version != version:
            continue
        runs = {idx: r for idx, r in s.runs.items() if r.mode == mode}
        tutorials = s.tutorials if mode == "classic" else []
        idle_mode = "classic" if s.version in ("legacy-v1","0.3.0") else "unknown"
        if runs or tutorials or (not s.runs and not s.tutorials and mode == idle_mode):
            result.append(replace(s, runs=runs, tutorials=tutorials))
    return result


def station_summary(cohort, source, quality, version, mode):
    runs = [r for s in cohort for r in s.runs.values()]
    ended = [r.end for r in runs if r.end]
    totals = {key: sum(value for row in ended if type(value := row.get(key)) in (int,float) and value >= 0)
              for key in ("seconds","kills","shots","hits","criticals","manual_hits","interceptions","crystals")}
    group = {"sessions":len(cohort),"attempts":len(runs),"wins":sum(r.outcome=="win" for r in runs),
             "defeats":sum(r.outcome=="loss" for r in runs),"drafts":sum(len(r.offers) for r in runs),**totals}
    data = {"analysis_version":3,"source":source,"quality":quality,"filters":{"version":version,"mode":mode},"groups":{"all":group}}
    from html import escape
    rows = "".join(f"<tr><th>{escape(k)}</th><td>{v:,.2f}</td></tr>" for k,v in group.items())
    page = (f'<!doctype html><html lang="en"><meta charset="utf-8"><title>VOLLEYWAKE · Station playtest</title>'
            f'<h1>Station playtest</h1><p>{escape(version)} · {escape(mode)} · {escape(source)}</p>'
            f'<table>{rows}</table></html>')
    return data, page


def analyze(root, output, source="human", config=None, version=None, mode=None):
    if not root.is_dir():
        raise ValueError("Girdi klasörü bulunamadı: " + str(root))
    cfg = targets(config)
    sessions, quality = collect(root)
    selected = [s for s in sessions if s.source == source]
    pairs = {(s.version, r.mode) for s in selected for r in s.runs.values()}
    pairs.update((s.version, "classic") for s in selected if s.tutorials)
    pairs.update((s.version, "classic" if s.version in ("legacy-v1","0.3.0") else "unknown") for s in selected if not s.runs and not s.tutorials)
    if version is not None and not (re.fullmatch(r"[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}", version) or version in ("legacy-v1","unknown")):
        raise ValueError("Geçersiz oyun sürümü.")
    if mode is not None and mode not in FAMILIES:
        raise ValueError("Geçersiz oyun modu.")
    candidates = sorted((v,m) for v,m in pairs if (version is None or v==version) and (mode is None or m==mode))
    chosen = next((p for p in candidates if p==("0.6.0","classic")), None)
    chosen = next((p for p in reversed(candidates) if p[1]=="campaign"), chosen)
    chosen = chosen or next((p for p in reversed(candidates) if p[1]=="classic"), None)
    chosen = chosen or (candidates[-1] if candidates else (version or "0.6.0", mode or "classic"))
    pairs.add(chosen)
    folder = output if source == "human" else output / source
    folder.mkdir(parents=True, exist_ok=True)
    versions = {s.version for s in selected}
    # Purchases happen in the hangar and remain attributed only to a version.
    spending = {v: {"transactions":sum(len(s.purchases) for s in selected if s.version==v),
                    "crystals":sum(sum(s.purchases) for s in selected if s.version==v),
                    "achievement_crystals":sum(s.purchase_bonuses for s in selected if s.version==v)} for v in sorted(versions)}
    available = [{"version":v,"mode":m,"href":f"report-{v}-{m}.html"} for v,m in sorted(pairs)]
    for v, m in sorted(pairs):
        cohort = subset(selected,v,m)
        # Product targets were set for Classic. Alternative modes are descriptive.
        inference_source = source if m == "classic" else "descriptive"
        groups = {"all": summarize(cohort,cfg,inference_source)}
        if source=="human":
            for label in ("unassisted","assisted","unknown"):
                groups[label] = summarize([s for s in cohort if s.help==label],cfg,inference_source)
        report_data = {"analysis_version":2,"source":source,"quality":quality,"targets":cfg,"groups":groups,
                       "filters":{"version":v,"mode":m},"available":available,"hangar_by_version":spending}
        if any(s.schema==3 for s in cohort):
            report_data,page=station_summary(cohort,source,quality,v,m)
        else:
            page = render(report_data,ROOT/"assets/fonts")
        encoded = json.dumps(report_data,ensure_ascii=False,indent=2,allow_nan=False)
        atomic(folder/f"report-{v}-{m}.html",page)
        atomic(folder/f"summary-{v}-{m}.json",encoded)
        if (v,m)==chosen:
            data = report_data
            atomic(folder/"report.html",page)
            atomic(folder/"summary.json",encoded)
    return data, folder


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--source", choices=SOURCES, default="human")
    parser.add_argument("--targets", type=Path)
    parser.add_argument("--version")
    parser.add_argument("--mode", choices=FAMILIES)
    args = parser.parse_args()
    try:
        data, folder = analyze(args.input, args.output, args.source, args.targets, args.version, args.mode)
    except (OSError, ValueError) as exc:
        parser.exit(2, str(exc) + "\n")
    q = data["quality"]
    print(f'{folder.resolve() / "report.html"}\nsource={args.source} sessions={data["groups"]["all"]["sessions"]} '
          f'files={q["files"]} duplicates={q["duplicates"]} rejected={len(q["rejected"])}')
    # Filenames stay on the reviewer's console. No filename enters the shareable report.
    paths = sorted(args.input.rglob("*.csv"), key=lambda p: str(p).casefold())
    for issue in q["rejected"] + q["notes"]:
        index = int(issue["file"].split()[-1]) - 1
        print(f'{issue["file"]} {paths[index].relative_to(args.input)} — {issue["issue"]}', file=sys.stderr)


if __name__ == "__main__":
    main()
