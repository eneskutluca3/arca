"""Gerçek eşyalarla ÇOK DOLU bagaj kıyası (asıl kullanım durumu).

Enes'in geri bildirimi: "Bu doluluk oranında (%60) uygulamaya ihtiyaç yok, elle dizerim; önemli olan
çok zor koşullarda iyi çalışması." Bu deney tam bunu ölçer:
  - Gerçek eşya kataloğu (bavul, koli, çanta, su, poşet…; boyut/ağırlık/özellik gerçekçi).
  - Veritabanındaki 4 araç bagajı; eşya hacmi toplamı bagaj hacminin %75 / %80 / %85 / %90'ı.
  - "Çözülebilir mi?" kesin çözücüyle (CP-SAT, 30 s, yalnız geometri) ve sezgisellerle sınanır.
    Herhangi biri tüm eşyaları yerleştirebiliyorsa örnek GEOMETRİK OLARAK ÇÖZÜLEBİLİR sayılır.
  - Uygulamanın gerçek ayarı (4 yöntemli portföy, 2 s, tüm kurallar) bu örneklerde ölçülür.
Çalıştırma:  python3 experiments/zor/zor_kiyas.py   →  experiments/zor/SONUC.md
"""
from __future__ import annotations

import random
import sys
from multiprocessing import Pool
from pathlib import Path
from statistics import mean

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "server"))

from arca.exact import exact_pack                       # noqa: E402
from arca.models import Item                            # noqa: E402
from arca.packing import Constraints                    # noqa: E402
from arca.portfolio import METHODS, best_of, run_method  # noqa: E402
from arca.quality import check                          # noqa: E402
from arca.vehicles import load_csv                      # noqa: E402

# ad, en, boy, yükseklik (cm), kg, özellikler, seçilme ağırlığı
KATALOG = [
    ("Kabin bavulu", 55, 40, 20, 8, {}, 3),
    ("Orta bavul", 65, 45, 26, 14, {}, 3),
    ("Büyük bavul", 75, 50, 30, 20, {}, 2),
    ("Sırt çantası", 45, 30, 20, 5, {"soft": True}, 3),
    ("Spor çantası", 60, 30, 30, 7, {"soft": True}, 2),
    ("Laptop çantası", 42, 30, 8, 3, {"fragile": True, "soft": True}, 1),
    ("Küçük koli", 30, 20, 20, 4, {}, 2),
    ("Koli", 40, 30, 30, 8, {}, 3),
    ("Büyük koli", 50, 40, 40, 12, {}, 1),
    ("Su (6×1,5 L)", 27, 18, 33, 9, {"upright": True}, 2),
    ("Market poşeti", 40, 25, 30, 3, {"soft": True}, 2),
    ("Ayakkabı kutusu", 35, 22, 13, 1, {}, 2),
    ("Bez paketi", 50, 30, 25, 3, {"soft": True}, 1),
    ("Cam eşya kolisi", 30, 20, 30, 6, {"fragile": True}, 1),
    ("Yumurta kolisi", 30, 20, 10, 1, {"fragile": True}, 1),
    ("Vakumlu yorgan", 50, 35, 15, 2, {"soft": True}, 1),
    ("Katlanır sandalye", 85, 15, 15, 4, {}, 1),
]
ARACLAR = ("renault-clio-4", "dacia-sandero-3", "dacia-duster-3", "volvo-xc40")
DOLULUK = (0.75, 0.80, 0.85, 0.90)
TEKRAR = 4


def ornek(t, fill, rng):
    V = t.W * t.D * t.H
    while True:
        items, vol = [], 0.0
        while vol < fill * V:
            ad, w, d, h, kg, ozl, _ = rng.choices(KATALOG, weights=[k[-1] for k in KATALOG])[0]
            if max(w, d, h) > max(t.W, t.D, t.H):
                continue
            items.append(Item(f"e{len(items)}", ad, w, d, h, kg, **ozl))
            vol += w * d * h
        if vol <= (fill + 0.03) * V:
            return items


def cases():
    rng = random.Random(30)
    tr = {v.id: v.trunk() for v in load_csv() if v.id in ARACLAR}
    return [(aid, tr[aid], f, ornek(tr[aid], f, rng)) for aid in ARACLAR for f in DOLULUK for _ in range(TEKRAR)]


def coz(args):
    i, kind, items, t = args
    if kind == "exact":                      # yalnız geometri, kural yok: "çözülebilir mi?" sorusu için
        r = exact_pack(items, t, time_limit=30).result
    elif kind.startswith("geo:"):
        r = run_method(kind[4:], items, t, Constraints.geometry_only(), 4.0, None)
    else:
        r = run_method(kind, items, t, Constraints(), 2.0, None)
    return i, kind, r


def main():
    cs = cases()
    jobs = []
    for i, (_, t, _, items) in enumerate(cs):
        jobs.append((i, "exact", items, t))
        jobs += [(i, "geo:" + m, items, t) for m in ("ems-sa", "ep-sa", "dive")]  # çözülebilirlik için
        jobs += [(i, m, items, t) for m in METHODS]
    with Pool(2) as p:
        out = p.map(coz, jobs, chunksize=1)
    R = {}
    for i, k, r in out:
        R[(i, k)] = r
    rows = []
    for i, (aid, t, f, items) in enumerate(cs):
        geo_ok = any(not R[(i, k)].unplaced for k in ("exact", "geo:ems-sa", "geo:ep-sa", "geo:dive"))
        app = best_of([R[(i, m)] for m in METHODS], items, t)
        old = R[(i, "ep-sa")]
        prev = best_of([R[(i, m)] for m in METHODS if m != "cpsat"], items, t)   # 23.11 portföyü (CP-SAT'sız)
        tot = sum(x.volume for x in items)
        rows.append(dict(aid=aid, f=f, n=len(items), geo=geo_ok, app=not app.unplaced, old=not old.unplaced,
                         prev=not prev.unplaced, app_n=len(app.placements), prev_n=len(prev.placements),
                         old_n=len(old.placements),
                         appv=app.placed_volume / tot, ok=check(app, t).ok,
                         fill=app.placed_volume / (t.W * t.D * t.H)))
    L = ["# Çok dolu bagaj — gerçek eşyalar (uygulama ayarı: 4 yöntem × 2 s, tüm kurallar)", "",
         f"{len(ARACLAR)} araç × {len(DOLULUK)} doluluk × {TEKRAR} örnek. 'Çözülebilir' = kesin çözücü (CP-SAT 30 s) ya da",
         "sezgiseller yalnız geometriyle hepsini yerleştirebildi. Başarı oranları yalnız çözülebilir örnekler üzerinden.", "",
         "| Eşya hacmi / bagaj | Örnek | Çözülebilir | Eski (19.11) | Portföy (23.11) | + CP-SAT (uygulama) | Yerleşen hacim | Ort. eşya | Ort. sığmayan: eski / 23.11 / yeni |",
         "|---|---|---|---|---|---|---|---|---|"]
    for f in DOLULUK:
        g = [r for r in rows if r["f"] == f]
        s = [r for r in g if r["geo"]]
        pct = lambda key: f"%{100*mean(r[key] for r in s):.0f}" if s else "—"
        un = lambda key: mean(r["n"] - r[key] for r in g)
        L.append(f"| %{f*100:.0f} | {len(g)} | {len(s)} | {pct('old')} | {pct('prev')} | {pct('app')} | "
                 f"%{100*mean(r['appv'] for r in g):.1f} | {mean(r['n'] for r in g):.1f} | "
                 f"{un('old_n'):.2f} / {un('prev_n'):.2f} / {un('app_n'):.2f} |")
    L += ["", f"Kural ihlali: {sum(not r['ok'] for r in rows)}"]
    txt = "\n".join(L) + "\n"
    (HERE / (sys.argv[1] if len(sys.argv) > 1 else "SONUC.md")).write_text(txt, encoding="utf-8")
    import json
    (HERE / "satirlar.json").write_text(json.dumps(rows, ensure_ascii=False, indent=1), encoding="utf-8")
    print(txt)


if __name__ == "__main__":
    main()
