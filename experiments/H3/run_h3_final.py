"""H3 (son sürüm, 14.12): uygulamanın kullandığı paralel portföy (2 s) ile CP-SAT kesin çözümünün karşılaştırılması.

Örnekler ve kesin model ilk H3 ile aynıdır (run_h3.py, tohum 2026); yalnızca sezgisel taraf, servisin bugünkü
algoritmasıdır (portfolio_pack). Çalıştırma: python3 experiments/H3/run_h3_final.py kolay|sikisik|ozet
"""
import csv
import json
import random
import statistics
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "server"))

from arca.exact import exact_pack                                     # noqa: E402
from arca.instances import TEST_TRUNK, TIGHT_TRUNK, random_instance   # noqa: E402
from arca.packing import Constraints                                  # noqa: E402
from arca.portfolio import default_workers, portfolio_pack, warm_up   # noqa: E402

SEED, SIZES, PER_SIZE, EXACT_TIME, TL = 2026, [4, 5, 6, 7, 8], 6, 60.0, 2.0
OUT = Path(__file__).resolve().parent
SETS = {"kolay": TEST_TRUNK, "sikisik": TIGHT_TRUNK}


def run(set_name):
    warm_up(default_workers())
    rng = random.Random(SEED)
    rows = []
    for n in SIZES:
        for k in range(PER_SIZE):
            trunk, items = random_instance(rng, n, SETS[set_name])
            U = trunk.usable_volume
            geo = portfolio_pack(items, trunk, constraints=Constraints.geometry_only(), time_limit=TL, polish_time=0.5)
            con = portfolio_pack(items, trunk, time_limit=TL, polish_time=0.5)
            ex = exact_pack(items, trunk, time_limit=EXACT_TIME, hint=geo)
            r = {"set": set_name, "n": n, "ornek": k,
                 "doluluk_orani": round(sum(i.volume for i in items) / U, 2), "exact_durum": ex.status,
                 "U_exact": round(ex.result.placed_volume / U * 100, 2),
                 "U_geo": round(geo.placed_volume / U * 100, 2), "U_kisitli": round(con.placed_volume / U * 100, 2)}
            r["fark_geo"] = round(r["U_exact"] - r["U_geo"], 2)
            r["fark_kisitli"] = round(r["U_exact"] - r["U_kisitli"], 2)
            rows.append(r)
    (OUT / f"h3_final_{set_name}.json").write_text(json.dumps(rows), encoding="utf-8")


def summarize():
    rows = []
    for s in SETS:
        rows += json.loads((OUT / f"h3_final_{s}.json").read_text(encoding="utf-8"))
    with open(OUT / "h3_final_sonuclar.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
    m = lambda key, rs: statistics.mean(r[key] for r in rs)   # noqa: E731
    lines = ["# H3 sonuçları (son sürüm, 14.12.2026) — uygulamanın algoritması vs CP-SAT", "",
             f"Tohum = {SEED}; n = {SIZES}, her n için {PER_SIZE} örnek; CP-SAT {EXACT_TIME:.0f} s (yalnız geometri);",
             f"sezgisel = paralel portföy, {TL:.0f} s. U = yerleşen hacim / kullanılabilir hacim (%). Fark = U_exact − U_sezgisel.", "",
             "| Set | n | Ort. doluluk | Kanıtlanmış optimum | U_exact | U_portföy (geo) | U_portföy (kurallı) | Fark geo | Fark kurallı |",
             "|---|---|---|---|---|---|---|---|---|"]
    for s in SETS:
        for n in SIZES:
            rs = [r for r in rows if r["set"] == s and r["n"] == n]
            opt = sum(r["exact_durum"] == "OPTIMAL" for r in rs)
            lines.append(f"| {s} | {n} | {m('doluluk_orani', rs):.2f} | {opt}/{len(rs)} | {m('U_exact', rs):.1f} | "
                         f"{m('U_geo', rs):.1f} | {m('U_kisitli', rs):.1f} | {m('fark_geo', rs):.2f} | {m('fark_kisitli', rs):.2f} |")
    for s in SETS:
        rs = [r for r in rows if r["set"] == s]
        lines.append(f"\n**{s}:** ortalama fark geo {m('fark_geo', rs):.2f} puan (en büyük {max(r['fark_geo'] for r in rs):.2f}), "
                     f"kurallı {m('fark_kisitli', rs):.2f} puan (en büyük {max(r['fark_kisitli'] for r in rs):.2f}); "
                     f"optimumu bulunan örnek (geo, fark ≤ 0,01): {sum(r['fark_geo'] <= 0.01 for r in rs)}/{len(rs)}")
    g, c = m('fark_geo', rows), m('fark_kisitli', rows)
    lines += ["", f"**H3 (ortalama fark < 10 puan):** geo {g:.2f} puan → {'SAĞLANDI' if g < 10 else 'SAĞLANMADI'}; "
                  f"kurallı (üst sınıra göre) {c:.2f} puan → {'SAĞLANDI' if c < 10 else 'SAĞLANMADI'}"]
    (OUT / "SONUC_final.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("\n".join(lines))


if __name__ == "__main__":
    summarize() if sys.argv[1:] == ["ozet"] else run(sys.argv[1])
