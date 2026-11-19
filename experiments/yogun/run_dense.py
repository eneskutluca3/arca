"""Yoğun (zor) bagajlar: hepsinin sığdığı BİLİNEN örnekler üzerinde algoritmanın başarısı.

Uygulamanın değeri, bagajın gerçekten zorlandığı durumlardadır (%80–100 doluluk). Bu yüzden
"mükemmel yerleşim" örnekleri üretilir: gerçek bir bagajın (veritabanından) belirli bir oranı,
rastgele giyotin kesitleriyle (bir kutuyu bir eksene dik düzlemle ikiye bölmek) n parçaya ayrılır;
her parça bir eşya olur. Böylece eşyaların HEPSİNİN sığdığı en az bir yerleşim kesin olarak vardır.

Ölçülen: algoritma bu eşyaların hepsini yerleştirebiliyor mu? (yalnız geometri ve tüm kurallar açık)
Not: Tüm kurallar açıkken bilinen yerleşim kuralları ihlal edebilir (ör. ağır eşya üstte kalmış olabilir);
bu yüzden kurallı sonuç için %100 her zaman mümkün olmayabilir — geometri sonucu aramanın gücünü gösterir.

Çalıştırma:  cd server && python3 ../experiments/yogun/run_dense.py [süre_s]
"""
from __future__ import annotations

import random
import sys
import time
from pathlib import Path
from statistics import mean

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "server"))

from arca.local_search import local_search_pack   # noqa: E402
from arca.models import Item, Trunk               # noqa: E402
from arca.packing import Constraints               # noqa: E402
from arca.quality import check                     # noqa: E402
from arca.vehicles import load_csv                 # noqa: E402

MIN_SIDE = 12.0   # cm — daha küçük parça üretme (gerçekçi eşya)


def guillotine(W, D, H, n, rng) -> list[tuple[float, float, float]]:
    boxes = [(W, D, H)]
    while len(boxes) < n:
        boxes.sort(key=lambda b: b[0] * b[1] * b[2], reverse=True)
        for k, b in enumerate(boxes):
            axes = [a for a in range(3) if b[a] >= 2 * MIN_SIDE]
            if axes:
                break
        else:
            break
        b = boxes.pop(k)
        a = rng.choice(axes)
        cut = round(rng.uniform(MIN_SIDE, b[a] - MIN_SIDE))
        b1, b2 = list(b), list(b)
        b1[a], b2[a] = cut, b[a] - cut
        boxes += [tuple(b1), tuple(b2)]
    return boxes


def instance(trunk: Trunk, fill: float, n: int, rng) -> list[Item]:
    # bagajın `fill` oranı: yükseklik küçültülerek (gerçekte en çok tavan boş kalır)
    parts = guillotine(trunk.W, trunk.D, round(trunk.H * fill, 1), n, rng)
    items = []
    for i, (w, d, h) in enumerate(parts):
        vol_l = w * d * h / 1000
        kg = round(vol_l * rng.uniform(0.08, 0.25), 1)          # bavul/koli yoğunluğu ≈ 0,08–0,25 kg/L
        fragile = vol_l < 15 and rng.random() < 0.25
        soft = not fragile and rng.random() < 0.2
        dims = rng.sample([w, d, h], 3)                          # kullanıcı ölçüyü rastgele sırayla girer
        items.append(Item(f"e{i}", f"eşya{i}", *dims, weight=kg, fragile=fragile, soft=soft))
    return items


def main():
    tl = float(sys.argv[1]) if len(sys.argv) > 1 else 1.0
    rng = random.Random(2027)
    trunks = {v.id: v.trunk() for v in load_csv()
              if v.id in ("renault-clio-4", "dacia-sandero-3", "dacia-duster-3", "volvo-xc40")}
    fills, ns, reps = (0.8, 0.9, 1.0), (8, 12), 5
    rows = []
    for tid, t in trunks.items():
        for fill in fills:
            for n in ns:
                for _ in range(reps):
                    items = instance(t, fill, n, rng)
                    tot = sum(i.volume for i in items)
                    res = {}
                    for name, c in (("geo", Constraints.geometry_only()), ("kurallı", Constraints())):
                        t0 = time.perf_counter()
                        r = local_search_pack(items, t, constraints=c, time_limit=tl, seed=0, stop_when_all_fit=True)
                        res[name] = (len(r.unplaced) == 0, r.placed_volume / tot, time.perf_counter() - t0,
                                     check(r, t).ok if name == "kurallı" else True)
                    rows.append((tid, fill, n, res))
    lines = [f"# Yoğun bagajlar — hepsinin sığdığı bilinen örnekler ({tl:g} s)", "",
             "Her hücre 4 bagaj × 5 örnek = 20 örnek. 'Hepsi' = tüm eşyaların yerleştiği örneklerin oranı;",
             "'Hacim' = yerleşen eşya hacminin toplam eşya hacmine oranı (ortalama).", "",
             "| Doluluk | Eşya | Hepsi (geo) | Hacim (geo) | Hepsi (kurallı) | Hacim (kurallı) | Kural ihlali |",
             "|---|---|---|---|---|---|---|"]
    for fill in fills:
        for n in ns:
            g = [r[3]["geo"] for r in rows if r[1] == fill and r[2] == n]
            k = [r[3]["kurallı"] for r in rows if r[1] == fill and r[2] == n]
            lines.append(f"| %{fill*100:.0f} | {n} | %{100*mean(x[0] for x in g):.0f} | %{100*mean(x[1] for x in g):.1f} | "
                         f"%{100*mean(x[0] for x in k):.0f} | %{100*mean(x[1] for x in k):.1f} | {sum(not x[3] for x in k)} |")
    out = "\n".join(lines) + "\n"
    (HERE / f"SONUC_{tl:g}s.md").write_text(out, encoding="utf-8")
    print(out)


if __name__ == "__main__":
    main()
