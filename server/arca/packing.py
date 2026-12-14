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

PUAN (merit) — geçerli adaylar arasından en küçük puanlı seçilir
----------------------------------------------------------------
  "zyx" (varsayılan): (z, y, x)          → önce en alçak, sonra en arka, sonra en sol
  "yzx"            : (y, z, x)          → önce arka duvarı doldur (yükleme sırasına uygun)
  "top"            : (z + h, y, x)      → üst yüzeyi en alçakta tutan konum/yön
Yerel arama, hangi kuralın o örnekte daha iyi olduğunu da arar.

YÖN TERCİHİ: Bir eşya için tercih edilen yön verilirse önce yalnızca o yön denenir;
o yönde hiç geçerli konum yoksa diğer yönlere geçilir. Böylece arama, yön
seçimini de değiştirebilir (puan kuralı tek başına hep aynı yönü seçerdi).

KISITLAR (Constraints)
---------------------
Geometrik kurallara ek olarak, bagaja özgü dört kural uygulanır (kapatılabilir;
deneylerde "kısıtlı" ve "yalnızca geometri" durumları karşılaştırılır):
  4. Kırılgan üste: Kırılgan bir eşyanın üst yüzüne başka eşya oturamaz.
       b'nin tabanı, kırılgan p'nin üstüne değiyorsa (z_b = z_p + h_p ve x-y
       izdüşümleri kesişiyorsa) konum geçersizdir.
  5. Ağır alta: Bir eşya, kendisinden hafif bir eşyanın üstüne oturamaz.
       b, p'nin üstüne oturuyorsa  ağırlık(b) ≤ ağırlık(p)  olmalıdır.
  6. Yükleme sırası: Her eşya, bagaj ağzından (y = D tarafı) düz itilerek
       yerine konabilmelidir; yani daha önce konmuş hiçbir eşya, b'nin ÖNÜNDE
       (y_p ≥ y_b + d_b) ve b ile x-z izdüşümü kesişecek şekilde duramaz.
       Böylece yerleştirme sırası, gerçekte uygulanabilir bir YÜKLEME sırasıdır.
  7. Dik durma: Dik durması gereken eşyanın yüksekliği değişmez (yön kısıtı,
       Item.orientations içinde).

Başlangıç sırası: öncelikliler önce, kırılganlar sona, sonra ağırdan hafife, sonra büyükten küçüğe.
(Öncelikli + kırılgan bir eşya önce konur ama kırılgan kuralı yine geçerlidir.)
Bu sıra kuralların doğal olarak sağlanmasına yardım eder (ağırlar önce konur → alta düşer).
"""
from __future__ import annotations

import time
from dataclasses import dataclass
from typing import Iterable, Sequence

from .models import EPS, Box, Item, PackingResult, Placement, Trunk


HEAVY_TOL_KG = 5.0      # 5. kural toleransı: üstteki en fazla 5 kg daha ağır olabilir (5 kg çanta 3 kg kolinin üstüne konabilir)
FRAGILE_SUPPORT = 0.9   # kırılgan eşya tabanının en az %90'ı SERT bir yüzeye (yumuşak çanta değil) oturmalı


@dataclass(frozen=True)
class Constraints:
    support_ratio: float = 0.7   # 3. kural (0 → destek kontrolü yok)
    fragile_top: bool = True     # 4. kural
    heavy_below: bool = True     # 5. kural
    loading_order: bool = True   # 6. kural
    soft_support: bool = True    # 7. kural: yumuşak eşyanın (çanta) üstüne sert eşya konmaz
    access: bool = True          # 8. kural (3.12): "kapağa yakın" eşyanın önü ve üstü boş kalır

    @staticmethod
    def geometry_only() -> "Constraints":
        """Yalnızca sınır + çakışmama (CP-SAT kesin modeliyle aynı gevşetme)."""
        return Constraints(support_ratio=0.0, fragile_top=False, heavy_below=False, loading_order=False,
                           soft_support=False, access=False)


def _inside(b: Box, t: Trunk) -> bool:
    return (b.x >= -EPS and b.y >= -EPS and b.z >= -EPS and
            b.x2 <= t.W + EPS and b.y2 <= t.D + EPS and b.z2 <= t.H + EPS)


def _overlap_area_xy(a: Box, b: Box) -> float:
    """İki kutunun taban izdüşümlerinin (x-y düzleminde) kesişim alanı."""
    wx = min(a.x2, b.x2) - max(a.x, b.x)
    wy = min(a.y2, b.y2) - max(a.y, b.y)
    return wx * wy if wx > 0 and wy > 0 else 0.0


DEFORM_SUPPORT = 0.45   # şekil alabilen eşya için yeterli taban desteği (poşet kenarlardan sarkar)


def support_fraction(b: Box, solids: Iterable[Box]) -> float:
    """Kutunun alt yüzünün yüzde kaçı bir şeyin üstüne oturuyor? (0–1)"""
    if b.z <= EPS:
        return 1.0
    area = sum(_overlap_area_xy(b, s) for s in solids if abs(s.z2 - b.z) <= 1e-3)
    return min(1.0, area / (b.dx * b.dy))


def _overlap_1d(a0: float, a1: float, b0: float, b1: float) -> bool:
    return a0 < b1 - EPS and b0 < a1 - EPS


def _rests_on(b: Box, s: Box) -> bool:
    """b'nin tabanı s'nin üst yüzüne oturuyor mu?"""
    return abs(s.z2 - b.z) <= 1e-3 and _overlap_area_xy(b, s) > 0


def _above(a: Box, f: Box) -> bool:
    """a, f'nin yukarısında mı (taban izdüşümleri kesişiyor ve a, f'nin üst yüzünden yukarıda başlıyor)?"""
    return a.z >= f.z2 - 1e-3 and _overlap_area_xy(a, f) > 1e-6


def _blocks_loading(p: Box, b: Box) -> bool:
    """p, b'nin önünde (ağız tarafında) durup b'nin itilerek yüklenmesini engelliyor mu?"""
    return (p.y >= b.y2 - EPS and _overlap_1d(p.x, p.x2, b.x, b.x2)
            and _overlap_1d(p.z, p.z2, b.z, b.z2))


def overlap_volume(a: Box, b: Box) -> float:
    ox = min(a.x2, b.x2) - max(a.x, b.x)
    oy = min(a.y2, b.y2) - max(a.y, b.y)
    oz = min(a.z2, b.z2) - max(a.z, b.z)
    return ox * oy * oz if ox > 0 and oy > 0 and oz > 0 else 0.0


AVOID_OVERLAP = 0.3     # "bu konuma koyma": eski yeriyle hacminin en fazla %30'u kadar örtüşebilir


def user_ok(b: Box, item: Item) -> bool:
    """Kullanıcının bu eşya için verdiği yönlendirmeye (bölge, kaçınılacak konum) uyuyor mu?"""
    if item.zone:
        c = {"x": b.x + b.dx / 2, "y": b.y + b.dy / 2, "z": b.z}
        for ax, lo, hi in item.zone:
            if c[ax] < lo - EPS or c[ax] > hi + EPS:
                return False
    for a in item.avoid:
        if overlap_volume(b, a) > AVOID_OVERLAP * b.volume:
            return False
    return True


def is_valid_position(b: Box, item: Item, trunk: Trunk, placed: Sequence[Placement],
                      c: Constraints) -> bool:
    """Aday konumun tüm kuralları sağlayıp sağlamadığı (1–8 + kullanıcı yönlendirmesi)."""
    if not _inside(b, trunk):
        return False
    if (item.zone or item.avoid) and not user_ok(b, item):
        return False
    if any(b.overlaps(o) for o in trunk.obstacles) or any(b.overlaps(p.box) for p in placed):
        return False
    if c.support_ratio > 0:
        solids = list(trunk.obstacles) + [p.box for p in placed]
        # şekil alabilen eşya (poşet) altındakinin üstüne yayılır: daha az destek yeter (15.12)
        need = min(c.support_ratio, DEFORM_SUPPORT) if item.deformable else c.support_ratio
        if support_fraction(b, solids) < need - EPS:
            return False
        if c.fragile_top and item.fragile and b.z > EPS:
            rigid = list(trunk.obstacles) + [p.box for p in placed if not p.item.soft]
            if support_fraction(b, rigid) < FRAGILE_SUPPORT - EPS:
                return False   # kırılgan eşya sallanmasın: neredeyse tamamen sert zemine otursun
    for p in placed:
        if c.fragile_top and not p.item.can_carry(item) and _rests_on(b, p.box):
            return False
        # Kırılganın ÜSTÜ BOŞ kalır (2.12): değmese bile kırılgan eşyanın üzerine (yukarısına) konmaz — fren/sarsıntıda
        # üstteki yük kayıp kırılganın üstüne düşebilir. 3.12: kullanıcı "üstüne hafif eşya konabilir" (light) ya da
        # "her şey konabilir" (any) dediyse yalnız buna uymayan eşyalar yasak (Item.can_carry).
        if c.fragile_top and not p.item.can_carry(item) and _above(b, p.box):
            return False
        if c.fragile_top and not item.can_carry(p.item) and _above(p.box, b):
            return False
        if c.heavy_below and _rests_on(b, p.box) and item.weight > p.item.weight + HEAVY_TOL_KG + 1e-9:
            return False
        if c.soft_support and p.item.soft and not item.soft and _rests_on(b, p.box):
            return False   # çanta ezilir / üstteki kutu devrilir
        if c.loading_order and _blocks_loading(p.box, b):
            return False
        # 8. kural (3.12): "kapağa yakın" eşya bagaj açılınca hiçbir şey kaldırmadan alınabilmeli →
        # önünde (ağız tarafında, aynı genişlik ve yükseklik aralığında) ve üstünde eşya olmaz.
        if c.access:
            if p.item.access and (_above(b, p.box) or _blocks_loading(b, p.box)):
                return False
            if item.access and (_above(p.box, b) or _blocks_loading(p.box, b)):
                return False
        # TERS YÖN: daha önce konmuş bir eşya, yeni eşyanın ÜSTÜNE denk geliyorsa (çıkıntının altına
        # kaydırma) aynı kurallar geçerli — kırılganın/çantanın üstünde sert eşya kalmasın, ağır üstte olmasın.
        if _rests_on(p.box, b):
            if c.fragile_top and not item.can_carry(p.item):
                return False
            if c.soft_support and item.soft and not p.item.soft:
                return False
            if c.heavy_below and p.item.weight > item.weight + HEAVY_TOL_KG + 1e-9:
                return False
    return True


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
    """Başlangıç sırası: öncelikliler önce; kırılganlar ve yumuşaklar (çanta) sona; ağırdan hafife; büyükten küçüğe."""
    return sorted(items, key=lambda it: (not it.priority, it.deformable, it.access, it.fragile, it.soft, -it.weight,
                                         -it.volume, it.id))


MERITS = ("zyx", "yzx", "top")


def _score(merit: str, x: float, y: float, z: float, dz: float) -> tuple[float, float, float]:
    if merit == "yzx":
        return (y, z, x)
    if merit == "top":
        return (z + dz, y, x)
    return (z, y, x)


def extreme_point_pack(items: Sequence[Item], trunk: Trunk, *,
                       order: Sequence[Item] | None = None,
                       constraints: Constraints = Constraints(),
                       merit: str = "zyx",
                       orientation_pref: dict[str, int] | None = None) -> PackingResult:
    """Eşyaları verilen sırayla uç nokta sezgiseliyle bagaja yerleştirir."""
    t0 = time.perf_counter()
    seq = list(order) if order is not None else default_order(items)

    solids: list[Box] = list(trunk.obstacles)   # izdüşüm için tüm katılar
    eps: set[tuple[float, float, float]] = {(0.0, 0.0, 0.0)}
    for o in trunk.obstacles:                    # engellerin üstü/yanı da aday köşe
        eps.update(_new_extreme_points(o, solids))

    result = PackingResult()
    for item in seq:
        oris = item.orientations()
        passes = [oris]
        if orientation_pref and item.id in orientation_pref:
            pref = oris[orientation_pref[item.id] % len(oris)]
            passes = [[pref], oris]           # önce tercih edilen yön, olmazsa hepsi
        best: tuple[tuple[float, float, float], Box] | None = None
        W, D, H = trunk.W + EPS, trunk.D + EPS, trunk.H + EPS
        for cand_oris in passes:
            # Adaylar puana göre SIRALANIR; kurallara uyan ilk aday zaten en iyisidir → geri kalanı
            # denetlenmez (sonuç aynı, kural denetimi sayısı çok azalır). Bagaja sığmayanlar ucuzca elenir.
            # eşitlikte yön listesindeki sıra korunur (k): önce tercih edilen / en yatık yön
            cands = sorted((_score(merit, x, y, z, dz), k, x, y, z, dx, dy, dz)
                           for (x, y, z) in eps for k, (dx, dy, dz) in enumerate(cand_oris)
                           if x + dx <= W and y + dy <= D and z + dz <= H)
            for score, _k, x, y, z, dx, dy, dz in cands:
                b = Box(x, y, z, dx, dy, dz)
                if is_valid_position(b, item, trunk, result.placements, constraints):
                    best = (score, b)
                    break
            if best is not None:
                break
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
