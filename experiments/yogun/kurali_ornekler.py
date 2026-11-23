"""Kurallara uyan, hepsinin sığdığı BİLİNEN yoğun örnekler (adil kıyas için).

run_dense.py'deki örneklerde eşyaların geometrik olarak sığdığı bilinir; ama ağırlık / kırılgan /
yumuşak özellikleri rastgele verildiği için kurallara uyan bir yerleşimin var olup olmadığı bilinmez.
Burada özellikler, bilinen yerleşime BAKILARAK verilir; böylece tüm kurallara uyan en az bir
yerleşim (ve onu sağlayan bir yükleme sırası) kesin olarak vardır:

  - Giyotin kesitlerinde parçaların KONUMU da tutulur.
  - Ağırlık: önce hacim × rastgele yoğunluk; sonra alttan üste gidilerek her parça, oturduğu
    parçaların en hafifinden en fazla 5 kg ağır olacak şekilde kırpılır  → "ağır alta" kuralı sağlanır.
  - Yumuşak (çanta): yalnızca üstünde hiçbir şey olmayan parçalar arasından seçilir.
  - Kırılgan: üstü boş, küçük (< 15 L) ve yumuşak bir parçanın üstüne oturmayan parçalardan seçilir.
  - Yükleme sırası: "alttaki üsttekinden önce" ve "arkadaki öndekinden önce" (x–z izdüşümü kesişiyorsa)
    bağıntılarıyla topolojik sıralama yapılır; bilinen yerleşim bu sırayla bağımsız kalite
    denetiminden (quality.check) geçirilir. Geçmeyen örnek kullanılmaz (sayısı raporlanır).
"""
from __future__ import annotations

import random
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "server"))

from arca.models import Box, Item, PackingResult, Placement, Trunk   # noqa: E402
from arca.quality import check                                       # noqa: E402

MIN_SIDE = 12.0


def guillotine_boxes(W, D, H, n, rng) -> list[Box]:
    boxes = [Box(0, 0, 0, W, D, H)]
    while len(boxes) < n:
        boxes.sort(key=lambda b: b.volume, reverse=True)
        for k, b in enumerate(boxes):
            axes = [a for a in range(3) if (b.dx, b.dy, b.dz)[a] >= 2 * MIN_SIDE]
            if axes:
                break
        else:
            break
        b = boxes.pop(k)
        a = rng.choice(axes)
        size = (b.dx, b.dy, b.dz)[a]
        cut = round(rng.uniform(MIN_SIDE, size - MIN_SIDE))
        if a == 0:
            boxes += [Box(b.x, b.y, b.z, cut, b.dy, b.dz), Box(b.x + cut, b.y, b.z, b.dx - cut, b.dy, b.dz)]
        elif a == 1:
            boxes += [Box(b.x, b.y, b.z, b.dx, cut, b.dz), Box(b.x, b.y + cut, b.z, b.dx, b.dy - cut, b.dz)]
        else:
            boxes += [Box(b.x, b.y, b.z, b.dx, b.dy, cut), Box(b.x, b.y, b.z + cut, b.dx, b.dy, b.dz - cut)]
    return boxes


def _xy(a: Box, b: Box) -> bool:
    return min(a.x2, b.x2) - max(a.x, b.x) > 1e-6 and min(a.y2, b.y2) - max(a.y, b.y) > 1e-6


def _on(a: Box, b: Box) -> bool:          # a, b'nin üstüne oturuyor
    return abs(b.z2 - a.z) <= 1e-3 and _xy(a, b)


def _front_of(p: Box, b: Box) -> bool:    # p, b'nin önünde (ağız tarafı) ve x–z izdüşümü kesişiyor
    return (p.y >= b.y2 - 1e-6 and min(p.x2, b.x2) - max(p.x, b.x) > 1e-6
            and min(p.z2, b.z2) - max(p.z, b.z) > 1e-6)


def loading_order(boxes: list[Box]) -> list[int] | None:
    n = len(boxes)
    before = {i: set() for i in range(n)}          # before[j] = j'den önce konması gerekenler
    for i in range(n):
        for j in range(n):
            if i != j and (_on(boxes[j], boxes[i]) or _front_of(boxes[j], boxes[i])):
                before[j].add(i)
    order, done = [], set()
    while len(order) < n:
        ready = sorted((i for i in range(n) if i not in done and before[i] <= done),
                       key=lambda i: (boxes[i].z, boxes[i].y, boxes[i].x))
        if not ready:
            return None
        order.append(ready[0])
        done.add(ready[0])
    return order


def ruled_instance(trunk: Trunk, fill: float, n: int, rng: random.Random):
    """(eşyalar, bilinen geçerli plan) ya da kurallı plan kurulamazsa None."""
    boxes = guillotine_boxes(trunk.W, trunk.D, round(trunk.H * fill, 1), n, rng)
    m = len(boxes)
    on = {j: [i for i in range(m) if _on(boxes[j], boxes[i])] for j in range(m)}
    top_free = [not any(_on(boxes[j], boxes[i]) for j in range(m)) for i in range(m)]
    weight = [round(b.volume / 1000 * rng.uniform(0.08, 0.25), 1) for b in boxes]
    for j in sorted(range(m), key=lambda j: boxes[j].z):
        if on[j]:
            weight[j] = min(weight[j], round(min(weight[i] for i in on[j]) + 5.0, 1))
    soft = [top_free[i] and rng.random() < 0.3 for i in range(m)]
    fragile = [top_free[i] and not soft[i] and boxes[i].volume / 1000 < 15
               and not any(soft[k] for k in on[i]) and rng.random() < 0.5 for i in range(m)]
    items = []
    for i, b in enumerate(boxes):
        dims = rng.sample([b.dx, b.dy, b.dz], 3)
        items.append(Item(f"e{i}", f"eşya{i}", *dims, weight=weight[i], fragile=fragile[i], soft=soft[i]))
    order = loading_order(boxes)
    if order is None:
        return None
    known = PackingResult(placements=[Placement(items[i], boxes[i], step=k + 1) for k, i in enumerate(order)])
    if not check(known, trunk).ok:
        return None
    return items, known


if __name__ == "__main__":
    from arca.vehicles import load_csv
    rng = random.Random(1)
    t = next(v.trunk() for v in load_csv() if v.id == "dacia-duster-3")
    ok = sum(ruled_instance(t, 0.9, 12, rng) is not None for _ in range(50))
    print(f"50 denemede kurallı bilinen plan: {ok}")
