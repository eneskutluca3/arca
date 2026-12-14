"""H2 (son sürüm, 14.12): servisin /pack işlevi uçtan uca — paralel portföy (2 s) + sığmayanlar için öneriler.

Ölçülen: api.pack() çağrısının duvar saati süresi (ağ hariç). Eşyalar instances.random_instance ile.
Çalıştırma (proje kökünden):  ARCA_NO_LOG=1 python3 experiments/H2/run_h2_final.py kolay|sikisik
İki set ayrı çalıştırılır; ikisi bitince SONUC_final.md yazılır.
"""
import csv
import json
import os
import random
import statistics
import sys
import time
from pathlib import Path

os.environ.setdefault("ARCA_NO_LOG", "1")
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "server"))

from arca import api                                                     # noqa: E402
from arca.instances import TEST_TRUNK, TIGHT_TRUNK, random_instance      # noqa: E402
from arca.portfolio import warm_up                                       # noqa: E402

SEED, SIZES, PER_SIZE = 2027, [5, 10, 15], 10
OUT = Path(__file__).resolve().parent
SETS = {"kolay": TEST_TRUNK, "sikisik": TIGHT_TRUNK}


def request(trunk, items):
    return api.PackRequest(
        trunk=api.TrunkIn(name=trunk.name, W=trunk.W, D=trunk.D, H=trunk.H,
                          obstacles=[api.ObstacleIn(x=o.x, y=o.y, z=o.z, dx=o.dx, dy=o.dy, dz=o.dz)
                                     for o in trunk.obstacles]),
        items=[api.ItemIn(id=i.id, name=i.name, w=i.w, d=i.d, h=i.h, weight=i.weight,
                          fragile=i.fragile, upright=i.upright) for i in items])


def run(set_name):
    warm_up(api._workers())
    rng = random.Random(SEED)
    rows = []
    for n in SIZES:
        for k in range(PER_SIZE):
            trunk, items = random_instance(rng, n, SETS[set_name])
            t = time.perf_counter()
            res = api.pack(request(trunk, items))
            dt = time.perf_counter() - t
            rows.append({"set": set_name, "n": n, "ornek": k, "sure_s": round(dt, 3),
                         "plan_ms": round(res.elapsed_ms), "oneri_ms": round(res.suggestions_ms),
                         "yerlesen": len(res.placements), "U": round(res.volume_utilization * 100, 2)})
    (OUT / f"h2_final_{set_name}.json").write_text(json.dumps(rows), encoding="utf-8")


def summarize():
    rows = []
    for s in SETS:
        rows += json.loads((OUT / f"h2_final_{s}.json").read_text(encoding="utf-8"))
    with open(OUT / "h2_final_sonuclar.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
    lines = ["# H2 sonuçları (son sürüm, 14.12.2026) — plan üretme süresi, uçtan uca servis işlevi", "",
             f"Tohum = {SEED}; her set ve n için {PER_SIZE} örnek. Ölçülen: api.pack() (paralel portföy, süre sınırı 2 s,",
             f"+ sığmayanlar için öneriler), ağ hariç. Ortam: {os.cpu_count()} çekirdekli Linux, {api._workers()} işçi süreç.", "",
             "| Set | n | Ortalama süre (s) | En kötü süre (s) | Ort. öneri süresi (ms) | Ort. yerleşen | Ort. hacim kullanımı (%) |",
             "|---|---|---|---|---|---|---|"]
    for s in SETS:
        for n in SIZES:
            rs = [r for r in rows if r["set"] == s and r["n"] == n]
            lines.append(f"| {s} | {n} | {statistics.mean(r['sure_s'] for r in rs):.2f} | {max(r['sure_s'] for r in rs):.2f} | "
                         f"{statistics.mean(r['oneri_ms'] for r in rs):.0f} | {statistics.mean(r['yerlesen'] for r in rs):.1f}/{n} | "
                         f"{statistics.mean(r['U'] for r in rs):.1f} |")
    worst = max(r["sure_s"] for r in rows)
    lines += ["", f"**En kötü süre:** {worst:.2f} s → H2 (< 3 s): {'SAĞLANDI' if worst < 3 else 'SAĞLANMADI'}"]
    (OUT / "SONUC_final.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("\n".join(lines))


if __name__ == "__main__":
    if sys.argv[1:] == ["ozet"]:
        summarize()
    else:
        run(sys.argv[1])
