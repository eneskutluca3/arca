"""Yerel arama (local search) ile uç nokta sezgiselinin iyileştirilmesi.

FİKİR
-----
Uç nokta sezgiseli eşyaları VERİLEN SIRAYLA yerleştirir; sonuç bu sıraya çok
bağlıdır. Yerel arama, sırayı küçük adımlarla değiştirip her seferinde
sezgiseli yeniden çalıştırır ve daha iyi sonuç veren sırayı saklar.

ARAMA UZAYI    : eşyaların tüm sıralamaları (n! permütasyon)
KOMŞULUK       : (a) iki eşyanın yerini değiştirme (swap)
                 (b) bir eşyayı alıp başka bir konuma taşıma (insert)
AMAÇ FONKSİYONU: f(sıra) = (yerleştirilen hacim, yerleştirilen eşya sayısı)
                 sözlük sırasıyla büyük olan daha iyidir.
KABUL KURALI   : f(yeni) ≥ f(mevcut) ise kabul (eşit olanlar da kabul edilir;
                 bu, düz bölgelerde "sıkışmayı" önler).
DURMA          : süre sınırı, art arda `max_no_improve` iyileşmesiz deneme
                 ya da tüm eşyaların yerleşmesi.

Her deneme tam bir uç nokta yerleştirmesidir; kısıtlar her denemede aynen
uygulandığı için bulunan her çözüm geçerlidir.
"""
from __future__ import annotations

import random
import time
from typing import Sequence

from .models import Item, PackingResult, Trunk
from .packing import Constraints, default_order, extreme_point_pack


def objective(r: PackingResult) -> tuple[float, int]:
    return (round(r.placed_volume, 6), len(r.placements))


def local_search_pack(items: Sequence[Item], trunk: Trunk, *,
                      constraints: Constraints = Constraints(),
                      time_limit: float = 1.0,
                      max_no_improve: int = 300,
                      seed: int = 0) -> PackingResult:
    t0 = time.perf_counter()
    rng = random.Random(seed)
    n = len(items)

    current = default_order(items)
    best_res = extreme_point_pack(items, trunk, order=current, constraints=constraints)
    best_val = cur_val = objective(best_res)
    iters, no_improve = 1, 0

    while (n >= 2 and len(best_res.placements) < n
           and no_improve < max_no_improve
           and time.perf_counter() - t0 < time_limit):
        cand = list(current)
        if rng.random() < 0.5:
            i, j = rng.sample(range(n), 2)
            cand[i], cand[j] = cand[j], cand[i]
        else:
            i = rng.randrange(n)
            it = cand.pop(i)
            cand.insert(rng.randrange(n), it)

        res = extreme_point_pack(items, trunk, order=cand, constraints=constraints)
        val = objective(res)
        iters += 1
        if val >= cur_val:
            no_improve = 0 if val > cur_val else no_improve + 1
            current, cur_val = cand, val
            if val > best_val:
                best_res, best_val = res, val
        else:
            no_improve += 1

    best_res.elapsed_s = time.perf_counter() - t0
    best_res.algorithm = "extreme-point + local-search"
    best_res.iterations = iters
    # adım numaralarını yeniden ver (en iyi sonuç zaten 1..k)
    return best_res
