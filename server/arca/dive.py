"""Rastgeleleştirilmiş açgözlü dalışlar (GRASP) — konum öncelikli, "boşluğu en iyi dolduran eşya".

NEDEN
-----
Uç nokta ve EMS kod çözücüleri EŞYA öncelikli çalışır: sıradaki eşya için en iyi konum aranır. Bagaj
çok doluyken doğru eşyanın doğru boşluğa denk gelmesi ancak doğru sıra tutturulursa olur. Burke,
Kendall ve Whitwell'in (2004) 2B şerit yerleştirmedeki "best-fit" fikri tersini yapar: önce BOŞLUK
seçilir, sonra o boşluğu EN İYİ DOLDURAN eşya ve yön seçilir.

ADIM
    1. Boş köşeler (maksimal boş alanların alt-arka-sol köşeleri) (z, y, x) sırasına dizilir; ilk K tanesi aday.
    2. Bu köşelere kalan tüm eşyalar ve tüm izinli yönler denenir; kurallara (1–7) uymayanlar elenir.
    3. Adaylar TEMAS oranına göre sıralanır:
           temas = (duvar, taban, tavan ve diğer eşyalarla değen yüzey alanı) / (eşyanın toplam yüzey alanı)
       Boşluğu tam dolduran eşya her yanından değer → temas en yüksek. Eşitlikte büyük eşya önce.
    4. Hiçbir eşya konamayan köşe "ölü" sayılır ve atlanır.
GRASP (Feo & Resende 1995): İlk dalış tamamen açgözlüdür (hep en iyi aday). Sonrakilerde en iyi aday
p olasılıkla, değilse sıradaki adaylar (geometrik dağılımla) seçilir; süre boyunca tekrarlanır, en çok
hacim yerleştiren dalış tutulur. Deneyde (experiments/yogun) özellikle sıkı geometride güçlü çıktı;
bu yüzden paralel portföyün bir üyesidir.
"""
from __future__ import annotations

import time
from typing import Sequence

from .ems import update_spaces
from .models import EPS, Box, Item, PackingResult, Placement, Trunk
from .packing import Constraints, is_valid_position


def _contact(b: Box, trunk: Trunk, solids: Sequence[Box]) -> float:
    """Kutunun duvar/taban/tavan ve diğer katılarla değen yüzey alanının toplam yüzeye oranı."""
    ax, ay, az = b.dy * b.dz, b.dx * b.dz, b.dx * b.dy
    c = 0.0
    if b.x <= EPS: c += ax
    if b.x2 >= trunk.W - 1e-3: c += ax
    if b.y <= EPS: c += ay
    if b.y2 >= trunk.D - 1e-3: c += ay
    if b.z <= EPS: c += az
    if b.z2 >= trunk.H - 1e-3: c += az
    for s in solids:
        # x yüzleri
        if abs(s.x2 - b.x) <= 1e-3 or abs(s.x - b.x2) <= 1e-3:
            wy = min(b.y2, s.y2) - max(b.y, s.y); wz = min(b.z2, s.z2) - max(b.z, s.z)
            if wy > 0 and wz > 0: c += wy * wz
        if abs(s.y2 - b.y) <= 1e-3 or abs(s.y - b.y2) <= 1e-3:
            wx = min(b.x2, s.x2) - max(b.x, s.x); wz = min(b.z2, s.z2) - max(b.z, s.z)
            if wx > 0 and wz > 0: c += wx * wz
        if abs(s.z2 - b.z) <= 1e-3 or abs(s.z - b.z2) <= 1e-3:
            wx = min(b.x2, s.x2) - max(b.x, s.x); wy = min(b.y2, s.y2) - max(b.y, s.y)
            if wx > 0 and wy > 0: c += wx * wy
    return c / (2 * (ax + ay + az))



def dive_pack(items: Sequence[Item], trunk: Trunk, *, constraints: Constraints = Constraints(),
              time_limit: float = 1.0, corners: int = 2, p_best: float = 0.6, seed: int = 0) -> PackingResult:
    """Rastgeleleştirilmiş açgözlü dalışlar (GRASP): her adımda en umut verici seçenek p_best olasılıkla,
    değilse sıradaki seçenekler (geometrik dağılımla) seçilir; süre boyunca tekrarlanır, en iyisi tutulur."""
    import random
    rng = random.Random(seed)
    start = time.perf_counter()
    items = sorted(items, key=lambda it: (not it.priority, -it.volume, it.id))
    n = len(items)
    md_all = min((min(i.w, i.d, i.h) for i in items), default=0.0)
    spaces0 = [(0.0, 0.0, 0.0, trunk.W, trunk.D, trunk.H)]
    for o in trunk.obstacles:
        spaces0 = update_spaces(spaces0, o, md_all)
    best_pl, best_vol, dives = [], -1.0, 0
    while True:
        dives += 1
        placed: list[Placement] = []
        solids: list[Box] = list(trunk.obstacles)
        used = [False] * n
        spaces, dead = spaces0, set()
        greedy = dives == 1
        while len(placed) < n:
            rem = [i for i in range(n) if not used[i]]
            cs = sorted({(s[0], s[1], s[2]) for s in spaces} - dead, key=lambda p: (p[2], p[1], p[0]))
            if not cs:
                break
            children = []
            for ci, (x, y, z) in enumerate(cs[:corners]):
                room = [s for s in spaces if s[0] == x and s[1] == y and s[2] == z]
                for i in rem:
                    it = items[i]
                    for (dx, dy, dz) in it.orientations():
                        if not any(dx <= s[3] - x + EPS and dy <= s[4] - y + EPS and dz <= s[5] - z + EPS for s in room):
                            continue
                        b = Box(x, y, z, dx, dy, dz)
                        if is_valid_position(b, it, trunk, placed, constraints):
                            children.append((ci, -_contact(b, trunk, solids), -it.volume, i, b))
            if not children:
                dead.add(cs[0])
                continue
            children.sort(key=lambda c: (c[1], c[2], c[0]))
            k = 0
            if not greedy:
                while k < len(children) - 1 and rng.random() > p_best:
                    k += 1
            _ci, _c, _v, i, b = children[k]
            used[i] = True
            placed.append(Placement(items[i], b, step=len(placed) + 1))
            solids.append(b)
            md = min((min(items[j].w, items[j].d, items[j].h) for j in rem if j != i), default=md_all)
            spaces = update_spaces(spaces, b, md)
        vol = sum(p.box.volume for p in placed)
        if vol > best_vol + 1e-9:
            best_vol, best_pl = vol, placed
        if len(best_pl) == n or time.perf_counter() - start >= time_limit:
            break
    res = PackingResult()
    res.placements = [Placement(p.item, p.box, step=k + 1) for k, p in enumerate(best_pl)]
    ids = {p.item.id for p in res.placements}
    res.unplaced = [it for it in items if it.id not in ids]
    res.elapsed_s = time.perf_counter() - start
    res.algorithm = "grasp-dive"
    res.iterations = dives
    return res
