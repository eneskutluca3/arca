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

    @property
    def volume(self) -> float:
        return self.w * self.d * self.h

    def orientations(self) -> list[tuple[float, float, float]]:
        """İzin verilen yönler (dx, dy, dz).
        Dik durması gereken eşya yalnızca yatayda 90° döndürülebilir (2 yön),
        diğerleri 6 farklı yönde konabilir."""
        if self.upright:
            cands = [(self.w, self.d, self.h), (self.d, self.w, self.h)]
        else:
            cands = list(permutations((self.w, self.d, self.h)))
        seen, out = set(), []
        for c in cands:
            if c not in seen:
                seen.add(c)
                out.append(c)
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
