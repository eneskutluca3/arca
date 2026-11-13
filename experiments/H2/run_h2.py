"""H2 deneyi: en fazla 15 eşya için yerleştirme planı 3 saniyenin altında üretilmeli.

Ölçülen: algoritmanın (uç nokta + benzetimli tavlama, tüm kısıtlar açık) toplam süresi.
Tavlama süre bütçesiyle çalışır (varsayılan 1 s); eşyaların hepsi sığarsa erken durur.
Ayrıca yalnızca uç nokta sezgiselinin (tek geçiş) süresi de raporlanır.
Çalıştırma (proje kökünden):  python3 experiments/H2/run_h2.py
"""
import csv
import random
import statistics
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "server"))

from arca.instances import TEST_TRUNK, TIGHT_TRUNK, random_instance  # noqa: E402
from arca.local_search import local_search_pack                      # noqa: E402
from arca.packing import extreme_point_pack                          # noqa: E402

SEED, SIZES, PER_SIZE, BUDGET = 2027, [5, 10, 15], 20, 1.0
OUT = Path(__file__).resolve().parent
rows = []
for set_name, trunk0 in [("kolay", TEST_TRUNK), ("sikisik", TIGHT_TRUNK)]:
    rng = random.Random(SEED)
    for n in SIZES:
        for k in range(PER_SIZE):
            trunk, items = random_instance(rng, n, trunk0)
            t = time.perf_counter(); ep = extreme_point_pack(items, trunk); t_ep = time.perf_counter() - t
            t = time.perf_counter(); sa = local_search_pack(items, trunk, time_limit=BUDGET); t_sa = time.perf_counter() - t
            rows.append({"set": set_name, "n": n, "ornek": k,
                         "sure_ep_ms": round(t_ep * 1000, 2), "sure_toplam_s": round(t_sa, 3),
                         "U_ep": round(ep.volume_utilization(trunk) * 100, 2),
                         "U_sa": round(sa.volume_utilization(trunk) * 100, 2),
                         "deneme_sayisi": sa.iterations})
with open(OUT / "h2_sonuclar.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)

lines = ["# H2 sonuçları — plan üretme süresi", "",
         f"Tohum = {SEED}; her set ve n için {PER_SIZE} örnek; tavlama süre bütçesi = {BUDGET:.0f} s; tüm kısıtlar açık.",
         "Ölçüm ortamı: geliştirme bilgisayarı (Python 3, tek iş parçacığı).", "",
         "| Set | n | EP süresi ort. (ms) | EP süresi en kötü (ms) | Toplam süre ort. (s) | Toplam süre en kötü (s) | U EP (%) | U EP+tavlama (%) |",
         "|---|---|---|---|---|---|---|---|"]
for set_name in ["kolay", "sikisik"]:
    for n in SIZES:
        rs = [r for r in rows if r["set"] == set_name and r["n"] == n]
        lines.append(f"| {set_name} | {n} | {statistics.mean(r['sure_ep_ms'] for r in rs):.1f} | {max(r['sure_ep_ms'] for r in rs):.1f} | "
                     f"{statistics.mean(r['sure_toplam_s'] for r in rs):.2f} | {max(r['sure_toplam_s'] for r in rs):.2f} | "
                     f"{statistics.mean(r['U_ep'] for r in rs):.1f} | {statistics.mean(r['U_sa'] for r in rs):.1f} |")
worst = max(r["sure_toplam_s"] for r in rows)
lines += ["", f"**En kötü toplam süre:** {worst:.2f} s → H2 (< 3 s): {'SAĞLANDI' if worst < 3 else 'SAĞLANMADI'}",
          "", "Not: Telefon–servis ağ gecikmesi uçtan uca testte (2. hafta) ayrıca ölçülecek."]
(OUT / "SONUC.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
print("\n".join(lines))
