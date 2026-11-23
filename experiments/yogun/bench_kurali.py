"""Kurallı yoğun kıyas: hepsinin KURALLARA UYARAK sığdığı bilinen örneklerde başarı oranı.

Çalıştırma:  python3 experiments/yogun/bench_kurali.py [süre_s]
Her örnek, portföydeki her yöntemle AYRI AYRI çözülür (her biri süre sınırı kadar); portföy sonucu
bunların en iyisidir — Mac'te bu yöntemler ayrı çekirdeklerde AYNI ANDA çalıştığı için toplam süre
artmaz. Karşılaştırılanlar:
  eski       : uç nokta + tavlama (ep-sa; 19.11 sürümü)
  ems-sa     : EMS kod çözücü + tavlama (tek yöntem, yeni)
  portföy-2  : ems-sa + ep-sa        (2 çekirdek)
  portföy-4  : + ems-sa-1 + dive     (4 çekirdek; uygulamadaki varsayılan)
Sonuç: experiments/yogun/KURALLI_<süre>s.md
"""
from __future__ import annotations

import random
import sys
import time
from multiprocessing import Pool
from pathlib import Path
from statistics import mean

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "server"))
sys.path.insert(0, str(HERE))

from kurali_ornekler import ruled_instance        # noqa: E402
from arca.portfolio import METHODS, best_of, run_method   # noqa: E402
from arca.quality import check                     # noqa: E402
from arca.vehicles import load_csv                 # noqa: E402

TRUNK_IDS = ("renault-clio-4", "dacia-sandero-3", "dacia-duster-3", "volvo-xc40")
FILLS, NS, REPS = (0.8, 0.9, 1.0), (8, 12, 16), 5


def cases():
    rng = random.Random(2028)
    trunks = {v.id: v.trunk() for v in load_csv() if v.id in TRUNK_IDS}
    out = []
    for tid in TRUNK_IDS:
        t = trunks[tid]
        for fill in FILLS:
            for n in NS:
                k = 0
                while k < REPS:
                    inst = ruled_instance(t, fill, n, rng)
                    if inst is None:
                        continue
                    out.append((tid, t, fill, n, inst[0]))
                    k += 1
    return out


def solve(args):
    idx, method, items, t, tl = args
    r = run_method(method, items, t, __import__("arca.packing", fromlist=["Constraints"]).Constraints(), tl, None)
    return idx, method, r


COMBOS = {"eski": ("ep-sa",), "ems-sa": ("ems-sa",), "portföy-2": ("ems-sa", "ep-sa"), "portföy-4": METHODS}


def main():
    tl = float(sys.argv[1]) if len(sys.argv) > 1 else 2.0
    cs = cases()
    with Pool(2) as pool:
        out = pool.map(solve, [(i, m, c[4], c[1], tl) for i, c in enumerate(cs) for m in METHODS])
    res = {(i, m): r for i, m, r in out}
    rows = {name: [] for name in COMBOS}
    for name, ms in COMBOS.items():
        for i, (tid, t, fill, n, items) in enumerate(cs):
            r = best_of([res[(i, m)] for m in ms], items, t)
            tot = sum(x.volume for x in items)
            rows[name].append((fill, n, not r.unplaced, r.placed_volume / tot, check(r, t).ok))
    lines = [f"# Kurallı yoğun kıyas — süre sınırı {tl:g} s (her yöntem)", "",
             "Her hücre 4 bagaj × 5 örnek = 20 örnek; her örnekte TÜM KURALLARA uyan bir yerleşimin var olduğu biliniyor",
             "(kurali_ornekler.py). Değer: tüm eşyaların yerleştiği örneklerin oranı (parantez içinde yerleşen hacim oranı).", "",
             "| Doluluk | Eşya | " + " | ".join(COMBOS) + " |", "|---|---|" + "---|" * len(COMBOS)]
    for fill in FILLS:
        for n in NS:
            cells = []
            for name in COMBOS:
                g = [x for x in rows[name] if x[0] == fill and x[1] == n]
                cells.append(f"%{100*mean(x[2] for x in g):.0f} ({100*mean(x[3] for x in g):.1f})")
            lines.append(f"| %{fill*100:.0f} | {n} | " + " | ".join(cells) + " |")
    lines.append("| **Toplam** | | " + " | ".join(
        f"**%{100*mean(x[2] for x in rows[nm]):.0f}** ({100*mean(x[3] for x in rows[nm]):.1f})" for nm in COMBOS) + " |")
    viol = {nm: sum(not x[4] for x in rows[nm]) for nm in COMBOS}
    lines += ["", f"Kural ihlali (bağımsız kalite denetimi): {viol}"]
    text = "\n".join(lines) + "\n"
    (HERE / f"KURALLI_{tl:g}s.md").write_text(text, encoding="utf-8")
    print(text)


if __name__ == "__main__":
    main()
