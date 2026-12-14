"""Şekil alabilen eşyalar için boşluk doldurma (15.12, Enes: "poşet şekil değiştirerek çoğu zaman sığar").

Arama, şekil alabilen eşyayı (poşet, torba, yorgan…) sabit bir biçim listesiyle dener; sert eşyalar yerleştikten
sonra kalan boşluklar ise çoğu zaman bu biçimlerin hiçbirine uymayan, dağınık kutulardır. Gerçekte poşet
boşluğun biçimini alır. Bu adım, aramanın sonunda dışarıda kalan her şekil alabilen eşya için kalan maksimal boş
alanlara (EMS) bakar ve eşyayı boşluğun biçiminde koyar:
  * taban boşluğun tabanı kadar (en çok eşyanın en uzun kenarının 2 katı), yükseklik hacmi koruyacak kadar;
  * poşet tam dolu değildir ve bastırılabilir: hacmin %60'ına kadar küçülebilir;
  * hiçbir kenar 6 cm'den ince olmaz; tüm kurallar (destek, yükleme sırası, yumuşak eşya…) yine denetlenir.
Sert eşyaların yerine dokunulmaz; bu yüzden amaç fonksiyonundaki "poşet hiçbir zaman bavulun yerini almaz"
ilkesi korunur.
"""
from __future__ import annotations

import math
import time
from typing import Sequence

from .ems import update_spaces
from .models import Box, Item, PackingResult, Placement, Trunk
from .packing import Constraints, is_valid_position

MIN_EDGE = 10.0     # poşetin içinde eşya var: 10 cm'den ince olmaz
MIN_VOLUME = 0.6      # bastırılınca hacmin en az bu kadarı kalır
MAX_STRETCH = 2.0     # bir kenar, eşyanın en uzun kenarının en çok bu katı olabilir
TIME_BUDGET = 0.25    # s; planın toplam süresi 3 s sınırının altında kalsın


def _shapes_for(space, item: Item) -> list[tuple[float, float, float]]:
    """Boşluğa uyan aday biçimler (dx, dy, dz): boşluğun tabanında yayılmış, eşyanın kendi tabanında ve
    yassılaşmış hâlleri. Hepsinde hacim, eşyanın hacminin %60-100'ü arasında."""
    x1, y1, z1, x2, y2, z2 = space
    lim = MAX_STRETCH * max(item.w, item.d, item.h)
    sx, sy, sz = min(x2 - x1, lim), min(y2 - y1, lim), min(z2 - z1, lim)
    if min(sx, sy, sz) < MIN_EDGE:
        return []
    V = item.volume
    out = []

    def add(fx, fy, h):
        fx, fy, h = min(fx, sx), min(fy, sy), min(h, sz)
        if min(fx, fy, h) < MIN_EDGE:
            return
        if fx * fy * h > V * 1.0001:                     # fazlası varsa yükseklikten kıs
            h = max(MIN_EDGE, V / (fx * fy))
        if fx * fy * h < MIN_VOLUME * V or h > sz + 1e-9:
            return
        d = (round(fx, 1), round(fy, 1), round(h, 1))
        if d not in out:
            out.append(d)

    add(sx, sy, max(MIN_EDGE, V / (sx * sy)))                       # boşluğun tabanına yayıl
    for a, b in ((item.w, item.d), (item.d, item.w)):
        add(a, b, V / (a * b))                                       # kendi tabanıyla
        for k in (1.3, 1.6):                                         # yassılaşarak genişle
            add(a * k, b * k, V / (a * b * k * k))
    return out


def _positions(space, dx: float, dy: float, step: float = 8.0):
    x1, y1, _, x2, y2, _ = space
    xs = sorted({x1, max(x1, x2 - dx)} | {x1 + i * step for i in range(int(max(0.0, x2 - dx - x1) // step) + 1)})
    ys = sorted({y1, max(y1, y2 - dy)} | {y1 + i * step for i in range(int(max(0.0, y2 - dy - y1) // step) + 1)})
    return [(x, y) for y in ys for x in xs]


def fill_deformables(result: PackingResult, items: Sequence[Item], trunk: Trunk,
                     constraints: Constraints = Constraints()) -> PackingResult:
    left = [it for it in result.unplaced if it.deformable and not it.fragile and not it.upright]
    if not left:
        return result
    spaces = [(0.0, 0.0, 0.0, trunk.W, trunk.D, trunk.H)]
    for b in list(trunk.obstacles) + [p.box for p in result.placements]:
        spaces = update_spaces(spaces, b, MIN_EDGE)
    placed = list(result.placements)
    t0 = time.perf_counter()
    for it in sorted(left, key=lambda i: -i.volume):
        done = False
        # önce alçak, sonra arka (yükleme sırasına uygun), sonra büyük boşluk
        for sp in sorted(spaces, key=lambda s: (s[2], s[1], -(s[3] - s[0]) * (s[4] - s[1]))):
            for dims in _shapes_for(sp, it):
                for x, y in _positions(sp, dims[0], dims[1]):
                    b = Box(x, y, sp[2], *dims)
                    if is_valid_position(b, it, trunk, placed, constraints):
                        placed.append(Placement(it, b, len(placed) + 1))
                        spaces = update_spaces(spaces, b, MIN_EDGE)
                        done = True
                        break
                    if time.perf_counter() - t0 > TIME_BUDGET:
                        break
                if done or time.perf_counter() - t0 > TIME_BUDGET:
                    break
            if done or time.perf_counter() - t0 > TIME_BUDGET:
                break
    if len(placed) == len(result.placements):
        return result
    got = {id(p.item) for p in placed}
    return PackingResult(placements=placed, unplaced=[i for i in result.unplaced if id(i) not in got],
                         elapsed_s=result.elapsed_s, algorithm=result.algorithm, iterations=result.iterations)
