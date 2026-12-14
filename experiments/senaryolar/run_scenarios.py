"""Gerçekçi senaryolar: algoritma (servisteki ayarlarla) vs. kesin çözücü (CP-SAT, yalnızca geometri = üst sınır).

Çalıştırma:  cd server && python3 ../experiments/senaryolar/run_scenarios.py
Çıktı:       experiments/senaryolar/SONUC.md ve sonuclar.csv
"""
from __future__ import annotations

import csv
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "server"))

from arca.exact import exact_pack            # noqa: E402
from arca.portfolio import portfolio_pack     # noqa: E402
from arca.quality import check                # noqa: E402
from arca.scenarios import SCENARIOS, trunk_of  # noqa: E402
from arca.suggest import suggest              # noqa: E402

TIME_LIMIT = float(sys.argv[1]) if len(sys.argv) > 1 else 1.0


def main() -> None:
    rows = []
    for s in SCENARIOS:
        t = trunk_of(s)
        items = list(s.items)
        doluluk = sum(i.volume for i in items) / t.usable_volume
        t0 = time.perf_counter()
        r = portfolio_pack(items, t, time_limit=TIME_LIMIT, polish_time=0.5)
        ms = (time.perf_counter() - t0) * 1000
        q = check(r, t)
        ex = exact_pack(items, t, time_limit=30)
        ex_n = len(ex.result.placements)
        sug = suggest(items, t, r) if r.unplaced else []
        rows.append(dict(
            senaryo=s.title, arac=t.name, bagaj=f"{t.W:.0f}×{t.D:.0f}×{t.H:.0f}",
            esya=len(items), doluluk=round(doluluk, 2),
            yerlesen=len(r.placements), cpsat_geo=ex_n, cpsat_durum=ex.status,
            ihlal=len(q.violations), yatiklik=round(q.yatiklik, 2), agir_alcak=round(q.agir_alcak, 2),
            sure_ms=round(ms), disarida=" + ".join(u.name for u in r.unplaced),
            oneri="; ".join(f"{x.item_name}: kabin={x.cabin_place or '-'} takas/çıkar="
                            f"{[o.remove_names for o in x.removals]}" for x in sug),
            ihlaller="; ".join(q.violations)))
        print(rows[-1])

    with open(HERE / "sonuclar.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)
    lines = ["# Gerçekçi senaryolar — algoritma vs. kesin çözücü", "",
             f"Algoritma: uygulamanın paralel portföyü (EMS/uç nokta + tavlama, kurallı CP-SAT, dalışlar), {TIME_LIMIT:g} s, tüm kurallar açık.",
             "CP-SAT: yalnızca geometri (kurallar yok) → sığabilecek eşya sayısı için üst sınır.", "",
             "| Senaryo | Araç (bagaj, cm) | Doluluk | Yerleşen | CP-SAT üst sınır | Kural ihlali | Yatıklık | Ağır alçakta | Süre |",
             "|---|---|---|---|---|---|---|---|---|"]
    for r in rows:
        lines.append(f"| {r['senaryo']} | {r['arac']} ({r['bagaj']}) | {r['doluluk']:.2f} | {r['yerlesen']}/{r['esya']} | "
                     f"{r['cpsat_geo']}/{r['esya']} | {r['ihlal']} | {r['yatiklik']:.2f} | {r['agir_alcak']:.2f} | {r['sure_ms']} ms |")
    lines += ["", "Sığmayanlar ve öneriler:", ""]
    lines += [f"- {r['senaryo']}: {r['disarida']} → {r['oneri']}" for r in rows if r["disarida"]]
    (HERE / "SONUC.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("\n".join(lines))


if __name__ == "__main__":
    main()
