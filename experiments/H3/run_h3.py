"""H3 deneyi: küçük örneklerde sezgisel yöntem ile CP-SAT kesin çözümünün karşılaştırılması.

Hedef (H3): hacim kullanımı farkı %10'un altında.
Çalıştırma (proje kökünden):  python3 experiments/H3/run_h3.py
Çıktılar: experiments/H3/h3_sonuclar.csv, experiments/H3/SONUC.md
"""
import csv
import random
import statistics
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "server"))

from arca.exact import exact_pack                      # noqa: E402
from arca.instances import TEST_TRUNK, TIGHT_TRUNK, random_instance  # noqa: E402
from arca.local_search import local_search_pack        # noqa: E402
from arca.packing import Constraints, extreme_point_pack  # noqa: E402

SEED = 2026
SIZES = [4, 5, 6, 7, 8]
PER_SIZE = 6
EXACT_TIME = 60.0
LS_TIME = 1.0
OUT = Path(__file__).resolve().parent

SETS = [("kolay", TEST_TRUNK), ("sikisik", TIGHT_TRUNK)]

rows = []
for set_name, base_trunk in SETS:
  rng = random.Random(SEED)
  for n in SIZES:
    for k in range(PER_SIZE):
        trunk, items = random_instance(rng, n, base_trunk)
        U = trunk.usable_volume
        geo = Constraints.geometry_only()
        ep_geo = extreme_point_pack(items, trunk, constraints=geo)
        ls_geo = local_search_pack(items, trunk, constraints=geo, time_limit=LS_TIME)
        ls_con = local_search_pack(items, trunk, time_limit=LS_TIME)
        ex = exact_pack(items, trunk, time_limit=EXACT_TIME, hint=ls_geo)
        row = {
            "set": set_name, "ornek": f"{set_name}_n{n}_{k}", "n": n,
            "toplam_esya_hacmi_L": round(sum(i.volume for i in items) / 1000, 1),
            "doluluk_orani": round(sum(i.volume for i in items) / U, 2),
            "exact_durum": ex.status, "exact_sure_s": round(ex.result.elapsed_s, 2),
            "hepsi_sigdi_exact": len(ex.result.unplaced) == 0,
            "U_exact": round(ex.result.placed_volume / U * 100, 2),
            "U_ust_sinir": round(ex.upper_bound_volume / U * 100, 2),
            "U_ep_geo": round(ep_geo.placed_volume / U * 100, 2),
            "U_ls_geo": round(ls_geo.placed_volume / U * 100, 2),
            "U_ls_kisitli": round(ls_con.placed_volume / U * 100, 2),
        }
        row["fark_ls_geo_puan"] = round(row["U_exact"] - row["U_ls_geo"], 2)
        row["fark_ls_kisitli_puan"] = round(row["U_exact"] - row["U_ls_kisitli"], 2)
        rows.append(row)
        print(row, flush=True)

with open(OUT / "h3_sonuclar.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
    w.writeheader()
    w.writerows(rows)

def m(key, rs): return statistics.mean(r[key] for r in rs)

lines = ["# H3 sonuçları — sezgisel vs CP-SAT kesin çözüm", "",
         f"Tohum = {SEED}; her set için n = {SIZES}, her n için {PER_SIZE} örnek; "
         f"CP-SAT süre sınırı = {EXACT_TIME:.0f} s; yerel arama (YA) = {LS_TIME:.0f} s.", "",
         "- U = yerleştirilen hacim / kullanılabilir bagaj hacmi (%). Fark = U_exact − U_sezgisel (yüzde puan).",
         "- Doluluk oranı = toplam eşya hacmi / bagaj hacmi (>1 ise eşyaların hepsi sığamaz).",
         "- Kesin model destek, kırılgan, ağırlık ve yükleme sırası kurallarını içermez → kısıtlı problem için **üst sınırdır**.",
         "- 'geo' = sezgisel de yalnızca geometri kurallarıyla çalıştı (birebir karşılaştırma).", ""]
for set_name, base_trunk in SETS:
    srows = [r for r in rows if r["set"] == set_name]
    lines += [f"## Set: {set_name} — {base_trunk.name}", "",
              "| n | ort. doluluk | CP-SAT optimum | U_exact | U_EP (geo) | U_EP+YA (geo) | U_EP+YA (kısıtlı) | Fark geo | Fark kısıtlı | ort. CP-SAT süresi (s) |",
              "|---|---|---|---|---|---|---|---|---|---|"]
    for n in SIZES:
        rs = [r for r in srows if r["n"] == n]
        opt = sum(r["exact_durum"] == "OPTIMAL" for r in rs)
        lines.append(f"| {n} | {m('doluluk_orani', rs):.2f} | {opt}/{len(rs)} | {m('U_exact', rs):.1f} | {m('U_ep_geo', rs):.1f} | "
                     f"{m('U_ls_geo', rs):.1f} | {m('U_ls_kisitli', rs):.1f} | {m('fark_ls_geo_puan', rs):.2f} | "
                     f"{m('fark_ls_kisitli_puan', rs):.2f} | {m('exact_sure_s', rs):.2f} |")
    lines += ["", f"**Ortalama fark (geo):** {m('fark_ls_geo_puan', srows):.2f} puan (en büyük {max(r['fark_ls_geo_puan'] for r in srows):.2f}).",
              f"**Ortalama fark (kısıtlı):** {m('fark_ls_kisitli_puan', srows):.2f} puan (en büyük {max(r['fark_ls_kisitli_puan'] for r in srows):.2f}).",
              f"**En küçük fark (geo):** {min(r['fark_ls_geo_puan'] for r in srows):.2f} (negatif olmamalı: kesin çözüm sezgiselden kötü olamaz).", ""]
geo_all, con_all = m('fark_ls_geo_puan', rows), m('fark_ls_kisitli_puan', rows)
lines += ["## H3 değerlendirmesi (ölçüt: ortalama fark < 10 puan)", "",
          f"- Tüm örnekler, geo: {geo_all:.2f} puan → {'SAĞLANDI' if geo_all < 10 else 'SAĞLANMADI'}",
          f"- Tüm örnekler, kısıtlı (üst sınıra göre): {con_all:.2f} puan → {'SAĞLANDI' if con_all < 10 else 'SAĞLANMADI'}"]
(OUT / "SONUC.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
print("\n".join(lines))
