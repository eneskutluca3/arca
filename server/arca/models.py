"""Arca veri modeli.

Koordinat sistemi (santimetre):
    x: bagaj genişliği  (0 = sol duvar → W = sağ duvar)
    y: bagaj derinliği  (0 = arka koltuk tarafı → D = bagaj ağzı)
    z: yükseklik        (0 = bagaj tabanı → H = tavan / bagaj rafı)

Eşyalar arkadan öne, alttan üste yerleştirilir; bu yüzden yerleştirme sırası
aynı zamanda gerçek hayattaki YÜKLEME sırasıdır.
"""
from __future__ import annotations

from dataclasses import dataclass, field
from itertools import permutations

EPS = 1e-6  # kayan nokta karşılaştırmaları için tolerans


@dataclass(frozen=True)
class Box:
    """Eksenlere paralel kutu: sol-arka-alt köşesi (x, y, z), boyutları (dx, dy, dz)."""
    x: float
    y: float
    z: float
    dx: float
    dy: float
    dz: float

    @property
    def x2(self) -> float: return self.x + self.dx
    @property
    def y2(self) -> float: return self.y + self.dy
    @property
    def z2(self) -> float: return self.z + self.dz
    @property
    def volume(self) -> float: return self.dx * self.dy * self.dz

    def lo(self, axis: int) -> float:
        return (self.x, self.y, self.z)[axis]

    def hi(self, axis: int) -> float:
        return (self.x2, self.y2, self.z2)[axis]

    def overlaps(self, o: "Box") -> bool:
        """İki kutunun İÇ hacimleri kesişiyor mu? (Yüzeyleri değmesi kesişme sayılmaz.)"""
        return (self.x < o.x2 - EPS and o.x < self.x2 - EPS and
                self.y < o.y2 - EPS and o.y < self.y2 - EPS and
                self.z < o.z2 - EPS and o.z < self.z2 - EPS)


# Yumuşak eşyalar (çanta, poşet, yorgan…) gerçekte bir miktar ezilerek boşluğa sokulur. Model: kırılgan
# olmayan yumuşak eşya, yüksekliği boyunca en fazla %20 sıkıştırılabilir (yüksekliğin 0,8'i). Sıkıştırılmış
# yön, normal yönlerin ARDINDAN aday olur; amaç fonksiyonu yerleşen kutu hacmini saydığı için arama
# sıkıştırmayı ancak gerektiğinde (aksi hâlde bir eşya dışarıda kalacaksa) seçer.
SQUEEZE = 0.8

# Şekil alabilen eşya (11.12, Enes'in önerisi): market poşeti, torba, yorgan, mont… Şekli kolayca değişir; bu yüzden
#  (1) önce sert eşyalar sığdırılır — şekil alabilen eşya hiçbir zaman bir bavulun yerini almaz (amaç fonksiyonu),
#  (2) en sona kalan boşluklara, HACMİ KORUNARAK başka biçimlerde girebilir: yassılaşır, uzar, kısalır.
# Biçimler: taban kenarları a, b katına çıkar, yükseklik 1/(a·b) katına iner (hacim aynı). Kenar 0,55–1,7 katı arası.
SHAPES = ((1.3, 1.3), (1.6, 1.0), (1.0, 1.6), (1.4, 0.7), (0.7, 1.4), (1.2, 1.2), (0.8, 0.8), (1.25, 0.8),
          (0.8, 1.25), (1.5, 1.2), (1.2, 1.5),
          # 15.12 (Enes: "poşet şekil değiştirerek çoğu zaman sığar"): daha yassı ve daha ince biçimler
          (1.6, 1.6), (2.0, 1.0), (1.0, 2.0), (1.8, 1.3), (1.3, 1.8), (0.6, 1.0), (1.0, 0.6))
# Poşet / torba genelde tam dolu değildir, bastırılınca hacmi azalır: en yassı biçimler bu oranlarla da denenir
DEFORM_SQUEEZE = (0.85, 0.7)
FLAT_SHAPES = ((1.6, 1.6), (2.0, 1.0), (1.0, 2.0), (1.8, 1.3), (1.3, 1.8), (1.5, 1.2), (1.2, 1.5))
FLAT_RATIO = 0.6     # kırılgan eşya bu orandan inceyse yalnız düz yatar (laptop 8/30 = 0,27)

# Kırılgan eşyanın üstüne ne konabilir (3.12, Enes'in önerisi)? Kırılganlık tek tip değil:
#   "none"  → hiçbir şey (cam vazo, tabak, kek): üstü tamamen boş kalır  [varsayılan]
#   "light" → yalnız hafif eşya (kılıfında laptop, kamera): en fazla LIGHT_ON_TOP_KG; ağırlığı girilmemişse
#             yalnız yumuşak ya da küçük (≤ LIGHT_UNKNOWN_L litre) eşya
#   "any"   → her şey (yalnız dikkatli taşınır; üst üste koyma kısıtı yok)
TOP_LOADS = ("none", "light", "any")
LIGHT_ON_TOP_KG = 3.0
LIGHT_UNKNOWN_L = 15.0


@dataclass(frozen=True)
class Item:
    """Kullanıcının eşyası (dikdörtgen prizma kabul edilir)."""
    id: str
    name: str
    w: float          # en
    d: float          # boy
    h: float          # yükseklik
    weight: float = 0.0   # kg
    fragile: bool = False  # kırılgan → üste
    upright: bool = False  # dik durmalı → yüksekliği değişemez
    priority: bool = False  # kullanıcı "mutlaka bagaja" dedi → önce bunlar sığdırılır
    soft: bool = False      # yumuşak (çanta vb.) → taşıyıcı yüzey olamaz; üstüne yalnızca yumuşak eşya
    top_load: str = ""      # kırılgan eşyanın üstüne konabilecek yük: none | light | any ("" = none)
    access: bool = False    # kapağa yakın, kolay ulaşılsın: önü ve üstü boş kalır (yolda lazım olacak çanta)
    # Kullanıcının plandan sonra verdiği yönlendirme (9.12, "bunun yeri burası olmasın"):
    zone: tuple = ()        # ((eksen, alt, üst), ...): eksen "x"/"y" eşyanın MERKEZİ, "z" TABANI için sınır (cm)
    avoid: tuple = ()       # (Box, ...): "bu konuma koyma" — bu kutularla hacminin %30'undan fazla örtüşemez
    deformable: bool = False  # şekil alabilir (poşet, yorgan…): son boşluklara biçim değiştirerek girer (11.12)

    @property
    def is_light(self) -> bool:
        """Kırılganın üstüne "hafif eşya" olarak konabilir mi?"""
        if self.weight > 0:
            return self.weight <= LIGHT_ON_TOP_KG + 1e-9
        return self.soft or self.volume <= LIGHT_UNKNOWN_L * 1000

    def can_carry(self, other: "Item") -> bool:
        """Kırılganlık açısından bu eşyanın üstünde / yukarısında `other` bulunabilir mi?"""
        if not self.fragile:
            return True
        tl = self.top_load if self.top_load in TOP_LOADS else "none"
        if tl == "any":
            return True
        if tl == "light":
            return other.is_light
        return False

    @property
    def volume(self) -> float:
        return self.w * self.d * self.h

    @property
    def squeezable(self) -> bool:
        """Sıkıştırılabilir mi? Yumuşak ve kırılgan değil (laptop çantası sıkıştırılmaz)."""
        return self.soft and not self.fragile

    @property
    def lies_flat(self) -> bool:
        """Kırılgan ve ince mi (en ince kenarı ortanca kenarın %60'ından az)? → yalnız düz yatırılır."""
        if not self.fragile or self.upright:
            return False
        a, b, _ = sorted((self.w, self.d, self.h))
        return a < FLAT_RATIO * b

    def base_orientations(self) -> list[tuple[float, float, float]]:
        """Sıkıştırmasız yönler."""
        if self.upright:
            cands = [(self.w, self.d, self.h), (self.d, self.w, self.h)]
        elif self.lies_flat:
            # ince kırılgan eşya (laptop, tablet, ayna…) yalnız DÜZ YATAR: en ince kenarı yükseklik olur.
            # Dik konup iki eşyanın arasına sıkıştırılırsa yandan ezilir / devrilir (2.12, Enes'in bulduğu).
            t = min(self.w, self.d, self.h)
            cands = [(a, b, c) for (a, b, c) in permutations((self.w, self.d, self.h)) if c == t]
        else:
            cands = list(permutations((self.w, self.d, self.h)))
        seen, out = set(), []
        for c in cands:
            if c not in seen:
                seen.add(c)
                out.append(c)
        return out

    def is_squeezed(self, dx: float, dy: float, dz: float) -> bool:
        """Bu kutu boyutları eşyanın sıkıştırılmış hâli mi? (Yalnız sıkıştırma hacmi belirgin azaltır;
        şekil değiştirmede hacim aynı kalır, yuvarlama farkı sayılmaz.)"""
        return dx * dy * dz < 0.97 * self.volume

    def is_reshaped(self, dx: float, dy: float, dz: float) -> bool:
        """Şekil alabilen eşya kendi ölçülerinden farklı bir biçimde mi konuldu?"""
        if not self.deformable:
            return False
        a, b = sorted((dx, dy, dz)), sorted((self.w, self.d, self.h))
        return any(abs(x - y) > 0.03 * y for x, y in zip(a, b))

    def shape_variants(self) -> list[tuple[float, float, float]]:
        """Şekil alabilen eşyanın alabileceği biçimler (yükseklik dikey; taban iki yönde).
        Önce hacmi koruyan biçimler (kenar en çok 2 katı, yükseklik 0,3-1,7 katı), sonra en yassı biçimlerin
        bastırılmış (hacmi %85 ve %70'e inmiş) hâlleri: poşet tam dolu değildir, üstüne eşya konunca yassılaşır."""
        out = []
        for a, b in SHAPES:
            c = 1 / (a * b)
            if not 0.3 <= c <= 1.7:
                continue
            for w, d in ((self.w, self.d), (self.d, self.w)):
                v = (round(w * a, 1), round(d * b, 1), round(self.h * c, 1))
                if min(v) >= 5:
                    out.append(v)
        for f in DEFORM_SQUEEZE:
            for a, b in FLAT_SHAPES:
                c = f / (a * b)
                for w, d in ((self.w, self.d), (self.d, self.w)):
                    v = (round(w * a, 1), round(d * b, 1), round(self.h * c, 1))
                    if min(v) >= 5:
                        out.append(v)
        return out

    def orientations(self) -> list[tuple[float, float, float]]:
        """İzin verilen yönler (dx, dy, dz).
        Dik durması gereken eşya yalnızca yatayda 90° döndürülebilir (2 yön),
        diğerleri 6 farklı yönde konabilir. Sıkıştırılabilir (yumuşak) eşyada her yönün
        yüksekliği %20 ezilmiş bir kopyası da eklenir (önce normal yönler gelir)."""
        out = self.base_orientations()
        if self.deformable and not self.fragile and not self.upright:
            seen = set(out)
            out = out + [v for v in self.shape_variants() if not (v in seen or seen.add(v))]
        elif self.squeezable:
            out = out + [(a, b, round(c * SQUEEZE, 3)) for (a, b, c) in out]
        return out


@dataclass(frozen=True)
class Trunk:
    """Bagaj: ana hacim W × D × H ve basitleştirilmiş engel kutuları (tekerlek davlumbazı vb.)."""
    name: str
    W: float
    D: float
    H: float
    obstacles: tuple[Box, ...] = ()

    @property
    def usable_volume(self) -> float:
        return self.W * self.D * self.H - sum(o.volume for o in self.obstacles)


@dataclass(frozen=True)
class Placement:
    item: Item
    box: Box
    step: int  # yükleme adımı (1'den başlar)


@dataclass
class PackingResult:
    placements: list[Placement] = field(default_factory=list)
    unplaced: list[Item] = field(default_factory=list)
    elapsed_s: float = 0.0
    algorithm: str = "extreme-point"
    iterations: int = 0          # yerel aramada denenen sıra sayısı

    @property
    def placed_volume(self) -> float:
        return sum(p.box.volume for p in self.placements)

    def volume_utilization(self, trunk: Trunk) -> float:
        """Hacim kullanımı = yerleştirilen hacim / kullanılabilir bagaj hacmi."""
        return self.placed_volume / trunk.usable_volume
