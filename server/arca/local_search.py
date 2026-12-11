"""Benzetimli tavlama (simulated annealing) ile yerleştirme sırasının ve yönlerin aranması.

FİKİR
-----
Kod çözücüler (uç nokta sezgiseli: packing.py, maksimal boş alanlar: ems.py) deterministiktir:
aynı girdiyle hep aynı planı üretir. Planı belirleyen üç "gen" vardır; arama bunları değiştirerek
daha iyi planlar arar:
    1. Eşya SIRASI                 (n! olasılık)
    2. Her eşyanın TERCİH EDİLEN YÖNÜ (en fazla 6 yön)
    3. KOD ÇÖZÜCÜ                   (uç nokta: "zyx", "yzx", "top";  EMS: "e_zyx", "e_yzx")
       Başlangıçta hepsi denenir; arama sırasında varsayılan olarak EMS kipleri arasında geçilir
       (yoğun kurallı örneklerde EMS daha başarılı ve ~3 kat hızlı; experiments/yogun/GELISTIRME.md).
Her aday gen dizisi, sezgisel yeniden çalıştırılarak değerlendirilir. Kısıtlar her
çalıştırmada aynen uygulandığından bulunan her çözüm geçerlidir.

KOMŞULUK (bir adımda biri rastgele uygulanır)
    swap   : iki eşyanın sırasını değiştir
    insert : bir eşyayı alıp başka konuma taşı
    rotate : bir eşyanın tercih edilen yönünü değiştir
    merit  : kod çözücüyü değiştir (düşük olasılıkla)

AMAÇ (sözlük sıralı, lexicographic):
       f = ( öncelikli eşyaların yerleşen hacmi,  yerleşen toplam hacim,  doğallık )
       Doğallık (bkz. naturalness): eşyalar en geniş yüzü altta mı yatıyor, ağırlık merkezi alçak mı?
       Aynı hacmi sığdıran planlar arasından en doğal/sağlam olanı seçilir.
       Önce kullanıcının "mutlaka bagaja" dediği eşyalar, sonra toplam hacim en büyüklenir.
       Tavlamadaki Δ için tek sayıya indirgenir:  g = 2·P/Vp + V/Vt
       (P, V: öncelikli/toplam yerleşen hacim; Vp, Vt: öncelikli/toplam eşya hacmi).
       Öncelikli hacimdeki her kayıp, toplam hacimdeki her kazançtan ağır basar.

KABUL (Metropolis kuralı):  Δ = f(yeni) − f(mevcut)
    Δ ≥ 0  → her zaman kabul
    Δ < 0  → e^(Δ / T) olasılıkla kabul
SICAKLIK: T, T0'dan T1'e süre boyunca geometrik azalır:  T(t) = T0 · (T1/T0)^(t / süre)
    T0 = 0,01 , T1 = T0/60 (yoğun örneklerde 0,01 / 0,03 / 0,08 / 0,2 denendi; en iyisi 0,01).
    Başta kötü adımları da kabul ederek yerel optimumdan kaçar, sona doğru
    yalnızca iyileştirmeleri kabul eder (yerel aramaya dönüşür).

BAŞLANGIÇ: Her kod çözücü varsayılan sırayla denenir; en iyisinden başlanır.
DURMA: süre dolunca, deneme sınırına (max_iters) ulaşınca ya da tüm eşyalar yerleşince.
max_iters verilirse sonuç makinenin hızından bağımsız, tamamen tekrarlanabilir olur.
"""
from __future__ import annotations

import math
import random
import time
from typing import Sequence

from .models import Item, PackingResult, Trunk
from .ems import EMS_MODES, ems_pack
from .packing import MERITS, Constraints, default_order, extreme_point_pack, support_fraction

ALL_MODES = MERITS + EMS_MODES   # başlangıçta hepsi denenir


def naturalness(r: PackingResult, trunk_height: float | None = None) -> float:
    """Planın ne kadar "doğal ve sağlam" olduğu (0–1, büyük olan iyi). İki parçalı:
      yatıklık  = Σ v_i · (taban alanı_i / en büyük yüz alanı_i) / Σ v_i
                  → 1: her eşya en geniş yüzü altta yatıyor
      alçaklık  = 1 − (AĞIRLIKLA ağırlıklı ortalama merkez yüksekliği / H)
                  → ağır eşyalar ne kadar alçaktaysa o kadar iyi (ağırlık yoksa hacimle)
      sağlamlık = Σ v_i · (tabanın desteklenen oranı_i) / Σ v_i   → eşyalar sarkmıyor
      doğallık  = (yatıklık + alçaklık + sağlamlık) / 3
    """
    if not r.placements:
        return 0.0
    tv = sum(p.box.volume for p in r.placements)
    flat = 0.0
    for p in r.placements:
        a, b, c = sorted((p.item.w, p.item.d, p.item.h))
        flat += p.box.volume * (p.box.dx * p.box.dy) / (b * c)
    flat /= tv
    H = trunk_height or max(p.box.z2 for p in r.placements)
    # ağır eşyalar alçakta olsun: ağırlık merkezi AĞIRLIKLA ağırlıklı (ağırlık girilmemişse hacimle)
    wts = [p.item.weight for p in r.placements]
    if sum(wts) <= 0:
        wts = [p.box.volume for p in r.placements]
    cog = sum(w * (p.box.z + p.box.dz / 2) for w, p in zip(wts, r.placements)) / sum(wts)
    # sağlamlık: eşyalar sarkmasın — tabanların desteklenen oranı (hacimle ağırlıklı; tabandakiler = 1)
    boxes = [p.box for p in r.placements]
    firm = sum(p.box.volume * support_fraction(p.box, boxes) for p in r.placements) / tv
    return (flat + (1 - cog / H) + firm) / 3


def objective(r: PackingResult, total_volume: float | None = None,
              priority_volume: float | None = None,
              trunk_height: float | None = None) -> tuple[float, float, float, float]:
    """(öncelikli hacim, SERT eşya hacmi, şekil alabilen eşya hacmi, doğallık) — sözlük sırasıyla karşılaştırılır:
    şekil alabilen eşya (poşet, yorgan…) hiçbir zaman sert bir eşyanın yerini almaz (11.12)."""
    pv = sum(p.box.volume for p in r.placements if p.item.priority)
    dv = sum(p.box.volume for p in r.placements if p.item.deformable)
    v = r.placed_volume - dv
    if total_volume:
        v /= total_volume
        dv /= total_volume
    if priority_volume:
        pv /= priority_volume
    return (round(pv, 9), round(v, 9), round(dv, 9), round(naturalness(r, trunk_height), 9))


def _scalar(val: tuple[float, ...], has_priority: bool) -> float:
    # hacmin her %1'i, doğallığın tamamından (0–1 → en fazla 0,005) daha değerli; şekil alabilen eşya yarı değerde
    return (2 * val[0] if has_priority else 0.0) + val[1] + 0.5 * val[2] + 0.005 * val[3]


def _flattest(it: Item) -> int:
    oris = it.base_orientations()      # başlangıçta sıkıştırma yok
    return max(range(len(oris)), key=lambda k: (oris[k][0] * oris[k][1], -k))


def local_search_pack(items: Sequence[Item], trunk: Trunk, *,
                      constraints: Constraints = Constraints(),
                      time_limit: float = 1.0,
                      max_no_improve: int | None = None,
                      max_iters: int | None = None,
                      stop_when_all_fit: bool = False,
                      polish_time: float | None = None,
                      seed: int = 0,
                      modes: Sequence[str] = EMS_MODES,
                      init_modes: Sequence[str] = ALL_MODES,
                      t0: float = 0.01, t1: float = 0.01 / 60) -> PackingResult:
    start = time.perf_counter()
    rng = random.Random(seed)
    n = len(items)
    total = sum(it.volume for it in items) or 1.0
    prio_total = sum(it.volume for it in items if it.priority)
    H = trunk.H
    has_prio = prio_total > 0

    def run(order, prefs, mode):
        if mode in EMS_MODES:
            return ems_pack(items, trunk, order=order, constraints=constraints, mode=mode,
                            orientation_pref=prefs)
        return extreme_point_pack(items, trunk, order=order, constraints=constraints,
                                  merit=mode, orientation_pref=prefs)

    # Başlangıç: her kod çözücüyü (uç nokta: zyx/yzx/top, EMS: e_zyx/e_yzx) varsayılan sırayla dene
    order = default_order(items)
    prefs = {it.id: _flattest(it) for it in items}   # başlangıçta her eşya en geniş yüzü altta
    best_res, merit, iters = None, MERITS[0], 0
    for mname in init_modes:
        r = run(order, prefs, mname)
        iters += 1
        if best_res is None or objective(r, total, prio_total, H) > objective(best_res, total, prio_total, H):
            best_res, merit = r, mname
        if stop_when_all_fit and len(best_res.placements) == n:
            break
    cur = (list(order), dict(prefs), merit)
    search_modes = tuple(modes) + ((merit,) if merit not in modes else ())
    cur_val = best_val = objective(best_res, total, prio_total, H)
    no_improve = 0

    fit_at: float | None = None   # her şeyin ilk sığdığı an (s)
    while n >= 1:
        if stop_when_all_fit and len(best_res.placements) == n:
            break   # yalnızca "sığar mı?" sorusu soruluyorsa (öneriler) burada dur
        elapsed = time.perf_counter() - start
        if polish_time is not None and len(best_res.placements) == n:
            # SÜRE POLİTİKASI: zor durumda tüm süre "sığdırmaya" harcanır; her şey sığınca
            # en fazla polish_time daha yalnızca planı doğallaştırmak için aranır, sonra durulur.
            fit_at = elapsed if fit_at is None else fit_at
            if elapsed - fit_at >= polish_time:
                break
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
            mname = rng.choice(search_modes)

        res = run(o, p, mname)
        iters += 1
        val = objective(res, total, prio_total, H)
        delta = _scalar(val, has_prio) - _scalar(cur_val, has_prio)
        if val >= cur_val or rng.random() < math.exp(delta / T):
            cur, cur_val = (o, p, mname), val
        if val > best_val:
            best_res, best_val, no_improve = res, val, 0
        else:
            no_improve += 1

    best_res.elapsed_s = time.perf_counter() - start
    best_res.algorithm = f"{best_res.algorithm} + simulated-annealing"
    best_res.iterations = iters
    return best_res
