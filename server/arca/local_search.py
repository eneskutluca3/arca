"""Benzetimli tavlama (simulated annealing) ile uç nokta sezgiselinin iyileştirilmesi.

FİKİR
-----
Uç nokta sezgiseli deterministiktir: aynı girdiyle hep aynı planı üretir. Planı
belirleyen üç "gen" vardır; arama bunları değiştirerek daha iyi planlar arar:
    1. Eşya SIRASI                 (n! olasılık)
    2. Her eşyanın TERCİH EDİLEN YÖNÜ (en fazla 6 yön)
    3. PUAN KURALI                  ("zyx", "yzx", "top")
Her aday gen dizisi, sezgisel yeniden çalıştırılarak değerlendirilir. Kısıtlar her
çalıştırmada aynen uygulandığından bulunan her çözüm geçerlidir.

KOMŞULUK (bir adımda biri rastgele uygulanır)
    swap   : iki eşyanın sırasını değiştir
    insert : bir eşyayı alıp başka konuma taşı
    rotate : bir eşyanın tercih edilen yönünü değiştir
    merit  : puan kuralını değiştir (düşük olasılıkla)

AMAÇ (sözlük sıralı, lexicographic):
       f = ( öncelikli eşyaların yerleşen hacmi,  yerleşen toplam hacim,  yerleşen eşya sayısı )
       Önce kullanıcının "mutlaka bagaja" dediği eşyalar, sonra toplam hacim en büyüklenir.
       Tavlamadaki Δ için tek sayıya indirgenir:  g = 2·P/Vp + V/Vt
       (P, V: öncelikli/toplam yerleşen hacim; Vp, Vt: öncelikli/toplam eşya hacmi).
       Öncelikli hacimdeki her kayıp, toplam hacimdeki her kazançtan ağır basar.

KABUL (Metropolis kuralı):  Δ = f(yeni) − f(mevcut)
    Δ ≥ 0  → her zaman kabul
    Δ < 0  → e^(Δ / T) olasılıkla kabul
SICAKLIK: T, T0'dan T1'e süre boyunca geometrik azalır:  T(t) = T0 · (T1/T0)^(t / süre)
    Başta kötü adımları da kabul ederek yerel optimumdan kaçar, sona doğru
    yalnızca iyileştirmeleri kabul eder (yerel aramaya dönüşür).

BAŞLANGIÇ: Her puan kuralı varsayılan sırayla denenir; en iyisinden başlanır.
DURMA: süre dolunca, deneme sınırına (max_iters) ulaşınca ya da tüm eşyalar yerleşince.
max_iters verilirse sonuç makinenin hızından bağımsız, tamamen tekrarlanabilir olur.
"""
from __future__ import annotations

import math
import random
import time
from typing import Sequence

from .models import Item, PackingResult, Trunk
from .packing import MERITS, Constraints, default_order, extreme_point_pack


def objective(r: PackingResult, total_volume: float | None = None,
              priority_volume: float | None = None) -> tuple[float, float, int]:
    pv = sum(p.box.volume for p in r.placements if p.item.priority)
    v = r.placed_volume
    if total_volume:
        v /= total_volume
    if priority_volume:
        pv /= priority_volume
    return (round(pv, 9), round(v, 9), len(r.placements))


def _scalar(val: tuple[float, float, int], has_priority: bool) -> float:
    return (2 * val[0] if has_priority else 0.0) + val[1]


def local_search_pack(items: Sequence[Item], trunk: Trunk, *,
                      constraints: Constraints = Constraints(),
                      time_limit: float = 1.0,
                      max_no_improve: int | None = None,
                      max_iters: int | None = None,
                      seed: int = 0,
                      t0: float = 0.03, t1: float = 0.0005) -> PackingResult:
    start = time.perf_counter()
    rng = random.Random(seed)
    n = len(items)
    total = sum(it.volume for it in items) or 1.0
    prio_total = sum(it.volume for it in items if it.priority)
    has_prio = prio_total > 0

    def run(order, prefs, merit):
        return extreme_point_pack(items, trunk, order=order, constraints=constraints,
                                  merit=merit, orientation_pref=prefs)

    # Başlangıç: her puan kuralını varsayılan sırayla dene
    order = default_order(items)
    prefs = {it.id: 0 for it in items}
    best_res, merit, iters = None, MERITS[0], 0
    for mname in MERITS:
        r = run(order, prefs, mname)
        iters += 1
        if best_res is None or objective(r, total, prio_total) > objective(best_res, total, prio_total):
            best_res, merit = r, mname
        if len(best_res.placements) == n:      # hepsi sığdı → daha iyisi olamaz
            break
    cur = (list(order), dict(prefs), merit)
    cur_val = best_val = objective(best_res, total, prio_total)
    no_improve = 0

    while n >= 1 and len(best_res.placements) < n:
        elapsed = time.perf_counter() - start
        if elapsed >= time_limit:
            break
        if max_no_improve is not None and no_improve >= max_no_improve:
            break
        if max_iters is not None and iters >= max_iters:
            break
        # soğuma ilerlemesi: deneme sınırı varsa denemeye, yoksa süreye göre (deterministik olsun)
        progress = iters / max_iters if max_iters else elapsed / time_limit
        T = t0 * (t1 / t0) ** progress

        o, p, mname = list(cur[0]), dict(cur[1]), cur[2]
        u = rng.random()
        if u < 0.35 and n >= 2:
            i, j = rng.sample(range(n), 2)
            o[i], o[j] = o[j], o[i]
        elif u < 0.65 and n >= 2:
            i = rng.randrange(n)
            it = o.pop(i)
            o.insert(rng.randrange(n), it)
        elif u < 0.95:
            it = rng.choice(items)
            p[it.id] = rng.randrange(len(it.orientations()))
        else:
            mname = rng.choice(MERITS)

        res = run(o, p, mname)
        iters += 1
        val = objective(res, total, prio_total)
        delta = _scalar(val, has_prio) - _scalar(cur_val, has_prio)
        if val >= cur_val or rng.random() < math.exp(delta / T):
            cur, cur_val = (o, p, mname), val
        if val > best_val:
            best_res, best_val, no_improve = res, val, 0
        else:
            no_improve += 1

    best_res.elapsed_s = time.perf_counter() - start
    best_res.algorithm = "extreme-point + simulated-annealing"
    best_res.iterations = iters
    return best_res
