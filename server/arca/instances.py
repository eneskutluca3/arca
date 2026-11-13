"""Deneyler ve testler için tekrarlanabilir rastgele örnek üretici.

Bagaj: 100 × 90 × 50 cm (genişlik × derinlik × yükseklik), iki tekerlek davlumbazı
(15 × 35 × 20 cm). Eşyalar: en 15–60, boy 15–50, yükseklik 10–40 cm (tamsayı),
ağırlık {1,2,5,8,12,18,25} kg, %15 kırılgan, %20 dik durmalı.
Aynı `seed` her zaman aynı örnekleri üretir (deneyler tekrarlanabilir).
"""
from __future__ import annotations

import random

from .models import Box, Item, Trunk

TEST_TRUNK = Trunk("Deney bagajı 100×90×50", W=100, D=90, H=50,
                   obstacles=(Box(0, 30, 0, 15, 35, 20), Box(85, 30, 0, 15, 35, 20)))

# Sıkışık örnekler için küçük bagaj (H3): eşyaların bir kısmı sığmaz, seçim gerekir.
TIGHT_TRUNK = Trunk("Küçük bagaj 80×60×45", W=80, D=60, H=45,
                    obstacles=(Box(0, 20, 0, 12, 25, 18), Box(68, 20, 0, 12, 25, 18)))


def random_instance(rng: random.Random, n: int, trunk: Trunk = TEST_TRUNK) -> tuple[Trunk, list[Item]]:
    items = []
    for i in range(n):
        items.append(Item(f"e{i}", f"eşya{i}",
                          w=rng.randint(15, 60), d=rng.randint(15, 50), h=rng.randint(10, 40),
                          weight=rng.choice([1, 2, 5, 8, 12, 18, 25]),
                          fragile=rng.random() < 0.15, upright=rng.random() < 0.2))
    return trunk, items
