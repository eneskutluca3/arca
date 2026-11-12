"""Uç nokta (Extreme Point) tabanlı yerleştirme sezgiseli.

Kaynak: Crainic, Perboli & Tadei (2008), Extreme point-based heuristics for
three-dimensional bin packing, INFORMS J. Computing 20(3), 368–384.

FİKİR
-----
Bir kutu yerleştirildiğinde, sonraki kutuların konabileceği "aday köşeler"
(uç noktalar, EP) üretilir. Her yeni kutu için tüm EP'ler ve tüm izinli yönler
denenir; geçerli olanlar arasından bir puan fonksiyonuna göre en iyisi seçilir.

EP ÜRETİMİ (Crainic vd. 2008)
---------------------------
(x, y, z) köşesine (dx, dy, dz) boyutlu kutu konunca üç köşe adayı oluşur:
    (x+dx, y, z)   (x, y+dy, z)   (x, y, z+dz)
Her aday, kendi ekseni DIŞINDAKİ iki eksen boyunca, negatif yönde ilk
çarptığı yüzeye (başka bir kutu, engel ya da duvar) kadar "itilir" (izdüşüm).
Böylece bir kutu en fazla 6 yeni EP üretir. İzdüşüm, boşlukların kutuların
arasında kalmasını önler ve kutuları duvarlara/birbirine yaslar.

GEÇERLİLİK
----------
Aday konum şu koşulları sağlamalıdır:
  1. Bagajın içinde kalmak:  0 ≤ x, x+dx ≤ W  (y ve z için de aynı)
  2. Hiçbir kutu ya da engelle iç hacim kesişimi olmamak
  3. Fiziksel destek: kutu tabandaysa (z = 0) destekli; değilse alt yüzünün
     en az `support_ratio` kadarı (varsayılan %70) altındaki kutuların
     üst yüzlerine oturmalı. (Havada duran kutu gerçek hayatta düşer.)

PUAN
----
Geçerli adaylar arasından (z, y, x) sözlük sırasına göre en küçüğü seçilir:
önce en alçak, sonra en arkadaki, sonra en soldaki konum. Bu, bagajı
alttan-üste ve arkadan-öne doldurur; yükleme sırası da buna uyar.

Kısıtlar (ağır alta, kırılgan üste) ve yerel arama 3. haftada eklenecek.
"""
from __future__ import annotations

import time
from typing import Iterable, Sequence

from .models import EPS, Box, Item, PackingResult, Placement, Trunk


def _inside(b: Box, t: Trunk) -> bool:
    return (b.x >= -EPS and b.y >= -EPS and b.z >= -EPS and
            b.x2 <= t.W + EPS and b.y2 <= t.D + EPS and b.z2 <= t.H + EPS)


def _overlap_area_xy(a: Box, b: Box) -> float:
    """İki kutunun taban izdüşümlerinin (x-y düzleminde) kesişim alanı."""
    wx = min(a.x2, b.x2) - max(a.x, b.x)
    wy = min(a.y2, b.y2) - max(a.y, b.y)
    return wx * wy if wx > 0 and wy > 0 else 0.0


def support_fraction(b: Box, solids: Iterable[Box]) -> float:
    """Kutunun alt yüzünün yüzde kaçı bir şeyin üstüne oturuyor? (0–1)"""
    if b.z <= EPS:
        return 1.0
    area = sum(_overlap_area_xy(b, s) for s in solids if abs(s.z2 - b.z) <= 1e-3)
    return min(1.0, area / (b.dx * b.dy))


def _project(p: tuple[float, float, float], axis: int, solids: Sequence[Box]) -> tuple[float, float, float]:
    """p noktasını `axis` ekseninde negatif yöne, ilk çarptığı yüzeye kadar iter."""
    others = [a for a in (0, 1, 2) if a != axis]
    best = 0.0  # duvar / taban
    for s in solids:
        top = s.hi(axis)
        if top > p[axis] + EPS or top <= best:
            continue
        # p'nin diğer iki koordinatı kutunun yüzü üzerinde mi?
        if all(s.lo(o) - EPS <= p[o] < s.hi(o) - EPS for o in others):
            best = top
    q = list(p)
    q[axis] = best
    return (q[0], q[1], q[2])


def _new_extreme_points(b: Box, solids: Sequence[Box]) -> list[tuple[float, float, float]]:
    cands = [((b.x2, b.y, b.z), 0), ((b.x, b.y2, b.z), 1), ((b.x, b.y, b.z2), 2)]
    out = []
    for point, own_axis in cands:
        for axis in (0, 1, 2):
            if axis != own_axis:
                out.append(_project(point, axis, solids))
    return out


def default_order(items: Sequence[Item]) -> list[Item]:
    """Başlangıç sırası: büyük hacimli eşyalar önce (First Fit Decreasing fikri)."""
    return sorted(items, key=lambda it: (-it.volume, it.id))


def extreme_point_pack(items: Sequence[Item], trunk: Trunk, *,
                       order: Sequence[Item] | None = None,
                       support_ratio: float = 0.7) -> PackingResult:
    """Eşyaları verilen sırayla uç nokta sezgiseliyle bagaja yerleştirir."""
    t0 = time.perf_counter()
    seq = list(order) if order is not None else default_order(items)

    solids: list[Box] = list(trunk.obstacles)   # çakışma ve destek için tüm katılar
    eps: set[tuple[float, float, float]] = {(0.0, 0.0, 0.0)}
    for o in trunk.obstacles:                    # engellerin üstü/yanı da aday köşe
        eps.update(_new_extreme_points(o, solids))

    result = PackingResult()
    for item in seq:
        best: tuple[tuple[float, float, float], Box] | None = None
        for (x, y, z) in eps:
            for (dx, dy, dz) in item.orientations():
                b = Box(x, y, z, dx, dy, dz)
                score = (z, y, x)
                if best is not None and score >= best[0]:
                    continue
                if not _inside(b, trunk):
                    continue
                if any(b.overlaps(s) for s in solids):
                    continue
                if support_fraction(b, solids) < support_ratio - EPS:
                    continue
                best = (score, b)
        if best is None:
            result.unplaced.append(item)
            continue
        b = best[1]
        solids.append(b)
        result.placements.append(Placement(item, b, step=len(result.placements) + 1))
        eps.discard((b.x, b.y, b.z))
        eps.update(_new_extreme_points(b, solids))

    result.elapsed_s = time.perf_counter() - t0
    return result
