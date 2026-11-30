"""Maksimal boş alanlar (Empty Maximal Spaces, EMS) ile yerleştirme kod çözücüsü.

KAYNAKLAR
  Lai & Chan (1997), "Developing a simulated annealing algorithm for the cutting stock problem",
      Computers & Industrial Engineering 32(1) — "fark işlemi" (difference process).
  Gonçalves & Resende (2013), "A biased random key genetic algorithm for 2D and 3D bin packing
      problems", Int. J. Production Economics 145(2) — EMS ile yerleştirme.

NEDEN (uç noktalar yetmedi)
  Hepsinin kurallara uyarak sığdığı BİLİNEN yoğun örneklerde (experiments/yogun/kurali_ornekler.py),
  uç nokta sezgiseline eşyalar bilinen doğru sırayla ve doğru yönle verilse bile örneklerin ancak
  yarısında hepsi yerleşebildi: uç nokta kümesi bazı köşeleri hiç üretmiyor. EMS kümesi bagajdaki boş
  hacmi, birbiriyle örtüşebilen "en büyük boş kutular" olarak eksiksiz tutar. Bir eşyanın geometrik
  olarak konabilmesi için bir EMS'nin içine sığması gerekir ve yeterlidir; bu yüzden çakışma
  denetimi neredeyse hiç boşa çalışmaz ve kod çözme ~3 kat hızlanır.

FARK İŞLEMİ
  Boş alan e = [x1,x2]×[y1,y2]×[z1,z2] ile yeni kutu b kesişiyorsa e silinir; yerine b'nin altı yanında
  kalan en fazla 6 parça eklenir (b'nin solu, sağı, arkası, önü, altı, üstü — her biri e'nin kalan tam
  genişliğinde, birbirleriyle örtüşebilir). Başka bir EMS'nin içinde kalan EMS'ler ve kalan en küçük
  eşyanın sığamayacağı kadar ince olanlar atılır.

YERLEŞTİRME (eşya öncelikli): sıradaki eşya için, sığdığı EMS'lerin alt-arka-sol köşeleri ve tüm
  izinli yönler adaydır; kurallara (1–7) uyan adaylardan puanı en küçük olan seçilir.
    "e_zyx": puan (z, y, x)  → önce en alçak, sonra en arka, sonra en sol
    "e_yzx": puan (y, z, x)  → önce arka duvarı doldur (yükleme sırasına uygun)
  Kırılgan ve yumuşak eşyaların üstüne sert eşya konamadığı için üstlerinde kalan boşluk çoğunlukla
  boşa gider. Bu yüzden onlar için puanın başına "tavana kalan mesafe" eklenir (top_pref):
    puan = (H − (z + h), ...)  → üstünde en az boşluk bırakan, tavana en yakın konum.
"""
from __future__ import annotations

import time
from typing import Sequence

from .models import EPS, Box, Item, PackingResult, Placement, Trunk
from .packing import Constraints, default_order, is_valid_position

Space = tuple[float, float, float, float, float, float]   # x1, y1, z1, x2, y2, z2

EMS_MODES = ("e_zyx", "e_yzx")


def _split(e: Space, b: Box) -> list[Space]:
    x1, y1, z1, x2, y2, z2 = e
    if not (b.x < x2 - EPS and b.x2 > x1 + EPS and b.y < y2 - EPS and b.y2 > y1 + EPS
            and b.z < z2 - EPS and b.z2 > z1 + EPS):
        return [e]
    out = []
    if b.x > x1 + EPS: out.append((x1, y1, z1, b.x, y2, z2))
    if b.x2 < x2 - EPS: out.append((b.x2, y1, z1, x2, y2, z2))
    if b.y > y1 + EPS: out.append((x1, y1, z1, x2, b.y, z2))
    if b.y2 < y2 - EPS: out.append((x1, b.y2, z1, x2, y2, z2))
    if b.z > z1 + EPS: out.append((x1, y1, z1, x2, y2, b.z))
    if b.z2 < z2 - EPS: out.append((x1, y1, b.z2, x2, y2, z2))
    return out


def _inside(a: Space, b: Space) -> bool:
    return (a[0] >= b[0] - EPS and a[1] >= b[1] - EPS and a[2] >= b[2] - EPS and
            a[3] <= b[3] + EPS and a[4] <= b[4] + EPS and a[5] <= b[5] + EPS)


def update_spaces(spaces: list[Space], b: Box, min_dim: float) -> list[Space]:
    """b yerleştirildikten sonraki maksimal boş alanlar (fark işlemi + eleme)."""
    new: list[Space] = []
    for e in spaces:
        for s in _split(e, b):
            if min(s[3] - s[0], s[4] - s[1], s[5] - s[2]) >= min_dim - EPS:
                new.append(s)
    new = list(dict.fromkeys(new))
    new.sort(key=lambda s: (s[3] - s[0]) * (s[4] - s[1]) * (s[5] - s[2]), reverse=True)
    kept: list[Space] = []
    for s in new:
        if not any(_inside(s, k) for k in kept):
            kept.append(s)
    return kept


def ems_pack(items: Sequence[Item], trunk: Trunk, *, order: Sequence[Item] | None = None,
             constraints: Constraints = Constraints(), mode: str = "e_zyx",
             orientation_pref: dict[str, int] | None = None, top_pref: bool = True,
             start: Sequence[Placement] = ()) -> PackingResult:
    """Eşyaları verilen sırayla EMS üzerinde yerleştirir (mode: e_zyx | e_yzx).
    `start`: önceden yerleşmiş (sabit) eşyalar — kalan eşyalar onların etrafındaki boşluklara konur (onarım)."""
    t0 = time.perf_counter()
    seq = list(order) if order is not None else default_order(items)
    yzx = mode.endswith("yzx")
    # sıranın kalanındaki en küçük eşya boyutu: bundan ince boş alanlar tutulmaz
    tail_min = [float("inf")] * (len(seq) + 1)
    for i in range(len(seq) - 1, -1, -1):
        tail_min[i] = min(tail_min[i + 1], min(seq[i].w, seq[i].d, seq[i].h))
    spaces: list[Space] = [(0.0, 0.0, 0.0, trunk.W, trunk.D, trunk.H)]
    for o in trunk.obstacles:
        spaces = update_spaces(spaces, o, tail_min[0] if seq else 0.0)
    result = PackingResult()
    fixed_ids = {pl.item.id for pl in start}
    for pl in start:
        result.placements.append(Placement(pl.item, pl.box, step=len(result.placements) + 1))
        spaces = update_spaces(spaces, pl.box, tail_min[0] if seq else 0.0)
    seq = [it for it in seq if it.id not in fixed_ids]
    tail_min = [float("inf")] * (len(seq) + 1)
    for i in range(len(seq) - 1, -1, -1):
        tail_min[i] = min(tail_min[i + 1], min(seq[i].w, seq[i].d, seq[i].h))
    H = trunk.H

    for idx, it in enumerate(seq):
        oris = it.orientations()
        if orientation_pref and it.id in orientation_pref:
            k0 = orientation_pref[it.id] % len(oris)
            oris = [oris[k0]] + oris[:k0] + oris[k0 + 1:]   # eşitlikte tercih edilen yön önce
        roof = top_pref and (it.fragile or it.soft)
        best = None
        for k, (dx, dy, dz) in enumerate(oris):
            for s in spaces:
                if dx > s[3] - s[0] + EPS or dy > s[4] - s[1] + EPS or dz > s[5] - s[2] + EPS:
                    continue
                x, y, z = s[0], s[1], s[2]
                key = (y, z, x) if yzx else (z, y, x)
                cand = ((round(H - z - dz, 3),) + key, k) if roof else (key, k)
                if best is not None and cand >= best[0]:
                    continue
                b = Box(x, y, z, dx, dy, dz)
                if is_valid_position(b, it, trunk, result.placements, constraints):
                    best = (cand, b)
        if best is None:
            result.unplaced.append(it)
            continue
        b = best[1]
        result.placements.append(Placement(it, b, step=len(result.placements) + 1))
        spaces = update_spaces(spaces, b, tail_min[idx + 1])

    result.elapsed_s = time.perf_counter() - t0
    result.algorithm = f"ems-{mode}"
    return result
