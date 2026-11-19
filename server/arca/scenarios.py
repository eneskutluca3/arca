"""Gerçekçi sınav seti: veritabanındaki GERÇEK bagajlar + gerçek hayattan eşya grupları.

Eşya ölçüleri tipik ürünlerden (yaklaşık): kabin bavulu 55×40×20 cm, orta boy sert bavul
65×45×26 cm, büyük bavul 75×50×30 cm, katlanmış bebek arabası 80×50×30 cm vb.
Bu set, algoritmanın "insan gözüyle mantıklı" plan üretip üretmediğini ölçmek için kullanılır
(experiments/senaryolar ve tests/test_scenarios).
"""
from __future__ import annotations

from dataclasses import dataclass

from .models import Item, Trunk
from .vehicles import load_csv


def _I(i, name, w, d, h, kg, **kw) -> Item:
    return Item(i, name, w, d, h, kg, **kw)


# Tipik eşyalar (fonksiyon: her senaryoda benzersiz kimlik için)
def kabin(i):    return _I(i, "Kabin bavulu", 55, 40, 20, 8)
def orta(i):     return _I(i, "Orta bavul", 65, 45, 26, 14)
def buyuk(i):    return _I(i, "Büyük bavul", 75, 50, 30, 20)
def sirt(i):     return _I(i, "Sırt çantası", 45, 30, 20, 5, soft=True)
def spor(i):     return _I(i, "Spor çantası", 60, 30, 30, 7, soft=True)
def laptop(i):   return _I(i, "Laptop çantası", 42, 30, 8, 3, fragile=True, soft=True)
def koli(i, kg=8): return _I(i, "Koli", 40, 30, 30, kg)
def su(i):       return _I(i, "Su (6×1,5 L)", 27, 18, 33, 9, upright=True)
def yumurta(i):  return _I(i, "Yumurta kolisi", 30, 20, 10, 1, fragile=True)
def poset(i):    return _I(i, "Market poşeti", 40, 25, 30, 3, soft=True)
def ayakkabi(i): return _I(i, "Ayakkabı kutusu", 35, 22, 13, 1)
def bebek(i):    return _I(i, "Bebek arabası (katlı)", 80, 50, 30, 8)
def bez(i):      return _I(i, "Bez paketi", 50, 30, 25, 3, soft=True)
def cam(i):      return _I(i, "Cam eşya kolisi", 30, 20, 30, 6, fragile=True)


@dataclass(frozen=True)
class Scenario:
    id: str
    title: str
    vehicle_id: str
    items: tuple[Item, ...]


SCENARIOS: tuple[Scenario, ...] = (
    Scenario("hafta-sonu", "Hafta sonu kaçamağı", "renault-clio-4",
             (kabin("a"), kabin("b"), sirt("c"), laptop("d"))),
    Scenario("market", "Haftalık market", "renault-clio-4",
             (koli("a"), koli("b", 6), su("c"), su("d"), yumurta("e"), poset("f"), poset("g"))),
    Scenario("aile-tatili", "Aile tatili (4 kişi)", "volvo-xc60-2",
             (buyuk("a"), buyuk("b"), orta("c"), kabin("d"), sirt("e"), sirt("f"), laptop("g"))),
    Scenario("tatil-suv", "Tatil, kompakt SUV", "dacia-duster-3",
             (buyuk("a"), orta("b"), orta("c"), sirt("d"), ayakkabi("e"))),
    Scenario("bebekli", "Bebekli gezi", "volvo-v60-2",
             (bebek("a"), orta("b"), orta("c"), bez("d"), kabin("e"))),
    Scenario("is-seyahati", "İş seyahati, sedan", "renault-talisman",
             (orta("a"), orta("b"), kabin("c"), laptop("d"), spor("e"))),
    Scenario("tasinma", "Taşınma kolileri", "dacia-sandero-3",
             (koli("a", 12), koli("b", 10), koli("c", 8), koli("d", 8), koli("e", 5), koli("f", 4))),
    Scenario("kirilgan", "Kırılganlar ve market", "dacia-duster-3",
             (cam("a"), cam("b"), orta("c"), koli("d"), koli("e", 6), yumurta("f"))),
    Scenario("elektrikli", "Elektrikli fastback", "polestar-2",
             (kabin("a"), kabin("b"), orta("c"), sirt("d"))),
    Scenario("sikisik", "Küçük hatchback, çok eşya", "renault-clio-4",
             (buyuk("a"), orta("b"), kabin("c"), sirt("d"), ayakkabi("e"))),
)


def trunk_of(s: Scenario) -> Trunk:
    v = {x.id: x for x in load_csv()}[s.vehicle_id]
    return v.trunk()
