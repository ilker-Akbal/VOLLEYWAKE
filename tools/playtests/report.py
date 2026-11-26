"""Self-contained HTML. All labels and chart values are rendered locally."""
from __future__ import annotations

import base64
import html
from pathlib import Path

ESC = lambda v: html.escape(str(v), quote=True)
NAMES = {"ricochet": "Sekme", "split": "Bölünme", "fusion": "Füzyon", "overcharge": "Aşırı Yük",
         "chain": "Zincir", "echo": "Yankı", "nova": "Nova", "capacitor": "Kapasitör", "warden": "Muhafız",
         "architect": "Mimar", "unknown": "Belirtilmedi", "standard": "Standart", "heavy": "Ağır",
         "prism": "Prizma", "pulse": "Halka", "timeout": "Süre doldu", "human": "Gerçek oyuncu",
         "synthetic": "SENTETİK", "qa": "Otomatik QA", "unclassified": "Sınıflandırılmamış",
         "unassisted": "Yardımsız", "assisted": "Yardımlı", "all": "Tümü"}
GOALS = {"unassisted_completion": "Yardımsız öğretici bitişi", "first_catch_seconds": "İlk yakalama",
         "first_hit_seconds": "İlk geri isabet", "first_run_completion": "İlk turu bitirme",
         "second_run": "Gönüllü ikinci tur", "third_run": "Gönüllü üçüncü tur"}
NAV = [("ozet", "Genel bakış"), ("ogretici", "Öğretici"), ("turlar", "Turlar ve boss’lar"),
       ("tekrar", "Tekrar oynama"), ("gucler", "Güç seçimleri"), ("ustalik", "Ustalık"), ("kalite", "Veri kalitesi")]


def fmt(v, places=0):
    if v is None:
        return "—"
    return f"{v:,.{places}f}".translate(str.maketrans(",.", ".,"))


def rat(m):
    return f'<b>{pct(m["value"])}</b><small>{fmt(m["num"])} / {fmt(m["den"])} · {fmt(m["sessions"])} oturum</small>'


def pct(value):
    return "—" if value is None else "%" + fmt(value * 100, 1)


def sample(s):
    return f'{fmt(s["n"])} / {fmt(s["eligible"])}'


def table(headers, rows):
    head = "".join(f"<th scope=col>{ESC(h)}</th>" for h in headers)
    body = "".join("<tr>" + "".join(f"<td>{x}</td>" for x in row) + "</tr>" for row in rows)
    return f'<div class="scroll"><table><thead><tr>{head}</tr></thead><tbody>{body}</tbody></table></div>'


def bars(rows, empty="Bu grafik için gözlem bulunmuyor."):
    if not rows or not any(d for _, _, d in rows):
        return f'<div class="blank">{ESC(empty)}</div>'
    return '<div class="bars">' + "".join(
        f'<div class="bar"><span>{ESC(k)}</span><div class="track"><i style="width:{min(100, 100*v/d) if d else 0:.2f}%"></i></div>'
        f'<span class="fraction">{fmt(v)} / {fmt(d)}</span></div>' for k, v, d in rows) + '</div>'


def card(title, body, description=""):
    return f'<article><h3>{ESC(title)}</h3>' + (f'<p class="muted">{ESC(description)}</p>' if description else "") + body + '</article>'


def dist_table(items, unit):
    return table(["Ölçüm", "Ort.", "Medyan", "p75", "p90", "Gözlem / uygun"], [
        [ESC(label) + (f" ({unit})" if unit else ""), *[fmt(d[k], 2) for k in ("mean", "median", "p75", "p90")], sample(d)] for label, d in items])


def kpi(label, value, note):
    return f'<div class="kpi"><span>{ESC(label)}</span><strong>{ESC(value)}</strong><small>{ESC(note)}</small></div>'


def group_view(g, key, source, cfg):
    sec = lambda anchor, title, body: f'<section id="{key}-{anchor}" data-section="{anchor}"><h2>{ESC(title)}</h2>{body}</section>'
    r, t, replay, master = g["runs"], g["tutorial"], g["replay"], g["mastery"]
    top = '<div class="kpis">' + "".join([kpi("Oturum", fmt(g["sessions"]), f'{g["closed"]} kapalı · {g["partial"]} yarım'),
        kpi("Öğretici bitişi", pct(t["completion"]["value"]), f'{t["completed"]} / {t["completion"]["den"]} sonucu bilinen'),
        kpi("Tamamlanan tur", fmt(r["finished"]), f'{r["started"]} başlangıç içinde'),
        kpi("İkinci tura geçiş", pct(replay["second"]["value"]), f'{replay["second"]["num"]} / {replay["second"]["den"]} ilk sonuç')]) + '</div>'
    top += f'<p class="muted">Ana tablolar için örneklem {g["closed"]} kapalı oturumdur. Grafiklerin yanında sayı / payda yer alır. Uzun çizgi, ölçümün yapılamadığını gösterir.</p>'
    if not g["sessions"]:
        title = "Henüz gerçek oyuncu oturumu yok" if source == "human" and key == "all" else "Bu grupta oturum yok"
        top += '<div class="empty"><div class="orbit" aria-hidden="true">◌</div><div><h3>' + title + '</h3><p>Onaylı CSV dosyalarını ilgili veri klasörüne ekleyip analizi yeniden çalıştırın.</p></div></div>'
    elif g["closed"] < cfg["min_sessions"]:
        top += f'<p class="notice">Küçük örneklem · {g["closed"]} kapalı oturum. Hipotezler için ölçüm başına en az {cfg["min_sessions"]} ayrı oturum gerekir.</p>'
    goal_rows = []
    for goal in g["goals"]:
        seconds = goal["key"].endswith("seconds")
        observed = fmt(goal["observed"], 2) + " sn" if seconds and goal["observed"] is not None else pct(goal["observed"])
        target = ("≤ " + fmt(goal["target"], 0) + " sn") if seconds else "≥ " + pct(goal["target"])
        m = goal["sample"]
        counts = sample(m) if seconds else f'{m["num"]} / {m["den"]}'
        status = "Ölçülemedi" if goal["observed"] is None else ("Teknik örnek" if source != "human" else "Az örnek" if goal["n"] < cfg["min_sessions"] else "Hedef içinde" if (goal["observed"] <= goal["target"] if seconds else goal["observed"] >= goal["target"]) else "İncelenecek")
        goal_rows.append([GOALS[goal["key"]], observed, target, counts, ESC(status)])
    if source != "descriptive": top += card("Ürün hedefleri", table(["Ölçüm", "Gözlem", "Hedef", "Sayı / payda", "Durum"], goal_rows),
                "İlk değerlendirme için yerel hedefler. Süre hedefi medyanı kullanır.")
    flags = []
    for f in g["flags"]:
        if "sample" in f:
            m = f["sample"]
            evidence = f'{m["num"]}/{m["den"]}, {m["sessions"]} oturum'
        else:
            evidence = " · ".join(f'{fmt(d["median"],2)} sn ({sample(d)})' for d in f["times"])
        flags.append(f'<li>{ESC(f["text"])} <small>{ESC(evidence)}</small></li>')
    msg = "Bu grupta karar desteği için yeterli gerçek oyuncu gözlemi yok." if source != "human" or g["closed"] < cfg["min_sessions"] else "Yeterli örnekleme ulaşan ölçümlerde yapılandırılmış inceleme koşulu oluşmadı."
    if source != "descriptive": top += card("İncelenecek tasarım hipotezleri", "<ul>" + "".join(flags) + "</ul>" if flags else f'<p>{msg}</p>')
    tutorial = card("İlk öğretici hunisi", bars([("Başladı", t["started"], t["started"]), ("Yakaladı", t["caught"], t["started"]),
                  ("Geri isabet sağladı", t["returned"], t["started"]), ("Tamamladı", t["completed"], t["started"])]),
                    "Her kapalı oturumun ilk öğreticisi. Basamaklar doğrudan kaydedilen olayları gösterir.")
    tutorial += card("Öğretici sonuçları", table(["Ölçüm", "Oran ve payda"], [[l, rat(t[k])] for l, k in [
        ("Tamamlama · sonucu bilinen başlangıçlar", "completion"), ("Yardımsız bitiş · yardımı ve sonucu bilinenler", "unassisted"),
        ("Yardımsız grupta bitiş · yardımsız başlayan ve sonucu bilinenler", "unassisted_group"),
        ("Kaydedilmiş terk · sonucu bilinenler", "abandon"), ("İlk salvo isabetsiz · sonucu bilinen ilk salvolar", "first_failed")]]))
    tutorial += card("İlk eylem süreleri", dist_table([("Öğretici · ilk yakalama", t["catch_time"]), ("Öğretici · ilk geri isabet", t["hit_time"]),
                     ("Tur · ilk yakalama", r["catch_time"]), ("Tur · ilk geri isabet", r["hit_time"])], "sn"))
    tutorial += card("İlk isabetten önce kaçan salvolar", dist_table([("Öğretici başına", t["misses_before_hit"])], "salvo"))
    runs = card("Tur sonuçları", table(["Sonuç", "Gözlem"], [
        ["Başladı", f'{r["started"]} tur / {g["closed"]} kapalı oturum'], ["Son olayı var", f'{r["ended"]} / {r["started"]}'],
        ["Doğal sonuç · zafer veya oyun içi yenilgi", f'{r["finished"]} / {r["started"]}'],
        ["Zafer · doğal sonuçlar içinde", rat(r["win"])], ["Yenilgi · doğal sonuçlar içinde", rat(r["loss"])],
        ["Oyuncu erken bitirdi · sonucu bilinen turlar", rat(r["early"])],
        ["Oturum kapanırken kesildi", f'{r["interrupted"]} / {r["started"]}'], ["Açık / belirsiz sonuç", f'{r["unknown"]} / {r["started"]}']]))
    runs += card("Dalgalara göre kayıp", bars([(f'Dalga {w["wave"]} · yenilgi', w["lost"], w["reached"]) for w in r["waves"]]) + table(["Dalga", "Ulaştı / ölçülebilen", "Son dalgası", "Yenildi / ulaştı", "Erken bitirdi / ulaştı"],
        [[f'{w["wave"]:02d}', f'{w["reached"]} / {w["arrival_den"]}', f'{w["last"]} / {w["arrival_den"]}', f'{w["lost"]} / {w["reached"]}', rat(w["abandon"])] for w in r["waves"]]))
    runs += card("Yenilgi nedenleri", bars([(NAMES[row["key"]], row["count"], row["den"]) for row in r["deaths"]]))
    runs += card("Boss karşılaşmaları", table(["Boss", "Gözlenen karşılaşma", "Zafer / sonuç ekranı"],
        [[NAMES[b["key"]], f'{b["encounters"]} / {sum(x["encounters"] for x in r["bosses"])}', rat(b["win"])] for b in r["bosses"]]),
        "Erken bitirilen boss turları sonuç paydasına dahildir. Eski CSV’lerde boss kimliği belirtilmemiş olabilir.")
    runs += card("Tur süresi", dist_table([("Simülasyon süresi", r["duration"])], "sn"))
    rep = card("Gönüllü tekrar hunisi", bars([("İlk sonuç ekranı", replay["first_results"], replay["first_started"]),
        ("İlk sonuçtan ikinci tura", replay["second"]["num"], replay["second"]["den"]),
        ("İkinci başlangıçtan üçüncüye", replay["third"]["num"], replay["third"]["den"])]),
        "Gönüllü geçiş, sonuçtaki tekrar düğmesi ile takip eden tur başlangıcının eşleşmesini gerektirir.")
    rep += card("Oturumun bittiği tur sayısı", bars([(f'{a["key"]} tur', a["count"], a["den"]) for a in replay["distribution"]]))
    rep += card("Oturum ve tekrar süresi", dist_table([("Oturum başına tur", replay["per_session"])], "tur") + dist_table([("Tekrar oynayanların toplam oyun süresi", replay["repeat_seconds"])], "sn"))
    rep += card("İlk turdan sonraki değişim", dist_table([("Skor farkı", replay["change"]["score"]), ("Dalga farkı", replay["change"]["wave"]), ("Süre farkı (sn)", replay["change"]["seconds"])], ""),
                "Her tekrar oturumunda sonraki turların ortalamasından ilk tur değeri çıkarılır. Her oturum bir gözlemdir.")
    powers = card("Tekliften seçime", bars([(NAMES[p["key"]], p["select"]["num"], p["select"]["den"]) for p in g["powers"]]))
    powers += card("Güç başına karar ve sonuç", table(["Güç", "Teklif / tüm teklifler", "Seçim", "Karar ort. (sn)", "Zafer", "Skor ort.", "Dalga ort."],
        [[NAMES[p["key"]], f'{p["offered"]} / {p["offers_total"]}', rat(p["select"]), stat_cell(p["decision"]), rat(p["win"]), stat_cell(p["score"]), stat_cell(p["wave"])] for p in g["powers"]]),
        "Teklif sayısı tüm geçerli sunumları kapsar. Seçim oranının paydası o gücü içeren, kararı kaydedilmiş tekliflerdir. Karar süresi eşleşen seçime aittir. Zafer, skor ve dalga, donanımı bilinen ve doğal sonuçlanan turlarda gözlenen ilişkilerdir. Nedensel etkiyi belirlemek karşılaştırmalı oyuncu testi gerektirir.")
    powers += card("Tüm seçimlerde karar süresi", dist_table([("Ön planda karar", g["decision"])], "sn"))
    combos = []
    for row in g["combos"]:
        word = row["key"]
        for name in NAMES:
            if name in ("ricochet","split","fusion","overcharge","chain","echo","nova","capacitor"):
                word = word.replace(name, NAMES[name])
        combos.append(("Güçsüz" if word == "∅" else word, row["count"], row["den"]))
    powers += card("Tur sonunda güç kombinasyonları", bars(combos), f'Son donanımı okunabilen {g["known_loadouts"]} tur / son olayı kaydedilmiş {r["ended"]} tur.')
    skills = card("Ustalık ve kapasite", table(["Ölçüm", "Oran", "Ölçülebilen tur / son olay"], [
        [lab, rat(master[k]), f'{master[k]["n"]} / {r["ended"]}'] for k, lab in [("catch","Kusursuz / tüm yakalamalar"), ("return","Kusursuz karşılık / tüm salvolar"),
        ("miss","İsabetsiz / tüm salvolar"), ("overflow_hurt","Taşan mermiyle alınan darbe / tüm darbeler"), ("overflow_damage","Taşan mermiye kaybedilen can / kaybedilen tüm can")]]))
    skills += card("Gözlenen sayaçlar", table(["Olay", "Toplam", "Tur / uygun"], [[label, fmt(master[k]["total"]), sample(master[k])]
        for k,label in [("perfect_catches","Kusursuz yakalama"),("perfect_returns","Kusursuz karşılık"),("missed_returns","İsabetsiz salvo"),("chains","Zincirleme imha"),("overflows","Hazne taşması")]]))
    skills += card("Tur içinde kusursuz yakalama", bars([(f"Dalga {i}", m["num"], m["den"]) for i,m in zip(g["wave_ids"], g["wave_precision"])]),
                   "Ardışık dalga sayaçlarının farkı. Payda o dalgada kaydedilmiş tüm yakalamalardır.")
    econ = g["economy"]
    skills += card("Tur başına kazanılan kristal", dist_table([("Tur ödülü",econ["run_crystals"])],"kristal"))
    if econ["challenge_clears"]:
        skills += card("Tamamlanan mücadeleler",bars([(row["key"],row["count"],row["den"]) for row in econ["challenge_clears"]]))
    if r["started"]:
        skills += card("Ekipman ve tur kuralları", table(["Kimlik","Tur / başlangıç"], [[ESC(row["key"]),f'{row["count"]} / {row["den"]}'] for row in econ["equipment"] + econ["rules"]]))
    return "".join([sec("ozet","Genel bakış",top), sec("ogretici","Öğretici ve ilk deneyim",tutorial), sec("turlar","Tur davranışı",runs),
                    sec("tekrar","Tekrar oynama",rep), sec("gucler","Güç dengesi",powers), sec("ustalik","Ustalık",skills)])


def stat_cell(d):
    return f'{fmt(d["mean"],2)}<small>{sample(d)}</small>'


def render(data, fonts):
    source, cfg, quality = data["source"], data["targets"], data["quality"]
    views = []
    for key, group in data["groups"].items():
        body = group_view(group, key, source if data.get("filters",{}).get("mode","classic") == "classic" else "descriptive", cfg)
        quality_body = table(["Dosya envanteri", "Sayı"], [[a, fmt(b)] for a,b in [("Taranan CSV",quality["files"]),("Tekil oturum",quality["unique"]),
            ("Yinelenen kopya",quality["duplicates"]),("Karantinaya alınan dosya",len(quality["rejected"]))]])
        quality_body += table(["Tekil oturum kaynağı", "Sayı / tekil"], [[NAMES[k], f'{v} / {quality["unique"]}'] for k,v in quality["sources"].items()])
        quality_body += f'<p>Bu grupta {group["partial"]} yarım oturumda {group["partial_tutorials"]} öğretici başlangıcı, {group["partial_runs"]} tur başlangıcı ve {group["partial_run_ends"]} tur sonu gözlendi. Ana davranış tabloları kapanışı kaydedilmiş oturumları kullanır.</p>'
        p = group["partial_observed"]
        if group["partial"]:
            quality_body += card("Yarım oturumlarda kaydedilen olaylar", table(["Olay", "Sayı / başlangıç"], [
                ["Kaydedilen öğretici bitişi", f'{p["completed"]} / {p["tutorials"]}'],
                ["Zafer veya oyun içi yenilgi", f'{p["natural_results"]} / {group["partial_runs"]}']])
                + dist_table([("İlk yakalama", p["catch_time"]), ("İlk geri isabet", p["hit_time"]), ("Sonu kaydedilmiş tur süresi", p["run_duration"])], "sn"),
                "Kaydın kesilme nedeni bilinmiyor. Bunlar kesintiye kadar görülen olaylardır.")
        items = [f'{w["file"]} · {w["issue"]}' for w in quality["rejected"] + quality["notes"]]
        items.extend(f"{k} · {v}" for k,v in group["warnings"].items())
        if items:
            quality_body += "<ul>" + "".join(f"<li>{ESC(x)}</li>" for x in items) + "</ul>"
        quality_body += card("Ölçülemeyen metrikler", "<p><b>D1, D3 ve D7 geri dönüşü · Ölçülemedi.</b> Dosyalar farklı günlerdeki aynı kişiyi ilişkilendirecek onaylı bir kod içermez. Tek oturum anahtarı yalnızca kopyaları ayıklamak içindir.</p><p>Eksik payda, eski şemada bulunmayan sayaç veya sıfır gözlem tabloda uzun çizgiyle gösterilir. Sürelerde gözlem / uygun sayısı, oranlarda olay / fırsat sayısı verilir.</p>")
        views.append(f'<div data-group="{key}"' + ("" if key=="all" else " hidden") + ">" + body + f'<section id="{key}-kalite"><h2>Veri kalitesi</h2>{quality_body}</section></div>')
    nav = "".join(f'<a href="#all-{anchor}" data-anchor="{anchor}">{label}</a>' for anchor,label in NAV)
    options = "".join(f'<option value="{key}">{NAMES[key]}</option>' for key in data["groups"])
    controls = f'<label>Yardım durumu<select id="group">{options}</select></label>' if len(data["groups"]) > 1 else ""
    filters = data.get("filters", {})
    partition_links = " ".join(f'<a href="{ESC(item["href"])}">{ESC(item["version"])} · {ESC(item["mode"])}</a>' for item in data.get("available", []))
    selector = f'<details class="cohorts"><summary>Sürüm ve mod · {ESC(filters.get("version",""))} · {ESC(filters.get("mode",""))}</summary><nav>{partition_links}</nav></details>'
    money = data.get("hangar_by_version",{}).get(filters.get("version"),{})
    selector += f'<p class="muted">Hangarda bu sürümde {money.get("transactions",0)} satın alma ve {money.get("crystals",0)} kristal harcama kaydedildi. Koleksiyon başarısı {money.get("achievement_crystals",0)} kristal kazandırdı. Harcama oturum düzeyindedir. Tekrar oranları aynı kurallardaki ardışık denemeleri kullanır.</p>'
    css = (Path(__file__).with_name("report.css")).read_text(encoding="utf-8")
    font_css = ""
    for name,filename in [("Barlow","Barlow-Regular.ttf"),("Barlow Condensed","BarlowCondensed-Bold.ttf")]:
        path = fonts/filename
        if path.is_file():
            encoded=base64.b64encode(path.read_bytes()).decode("ascii")
            font_css+=f'@font-face{{font-family:"{name}";src:url(data:font/ttf;base64,{encoded}) format("truetype");font-weight:100 900;font-display:swap}}'
    licenses = (fonts/"Barlow-OFL.txt").read_text(encoding="utf-8") if (fonts/"Barlow-OFL.txt").is_file() else ""
    return f"""<!doctype html><html lang="tr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>GeriGonder · Oyuncu testi · {NAMES[source]}</title><style>{font_css}{css}</style></head>
<body><header><div class="brand"><span class="brandmark" aria-hidden="true">◈</span> GERI<span>GONDER</span></div><span class="dataset">{NAMES[source]}</span></header>
<div class="layout"><aside><nav aria-label="Rapor bölümleri">{nav}</nav></aside><main><div class="title"><div><h1>Oyun testi raporu</h1></div>{controls}</div>{selector}
{''.join(views)}</main></div><footer>GeriGonder · Yerel test analizi<details><summary>Yazı tipi lisansı</summary><pre>{ESC(licenses)}</pre></details></footer>
<script>const select=document.getElementById('group');if(select)select.onchange=()=>{{document.querySelectorAll('[data-group]').forEach(e=>e.hidden=e.dataset.group!==select.value);document.querySelectorAll('[data-anchor]').forEach(e=>e.href='#'+select.value+'-'+e.dataset.anchor);history.replaceState(null,'',location.href.split('#')[0]);window.scrollTo(0,0);}};</script></body></html>"""
