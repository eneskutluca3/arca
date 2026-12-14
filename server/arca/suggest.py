"""Sığmayan eşyalar için öneriler (H6).

Formdaki tanım: "sığmayan eşyaların listelenmesi ve her biri için bir öneri sunulması
(hafif eşyalar için kabin içi alternatif yer, ağır eşyalar için hangi eşya çıkarılırsa
geri kalanların sığacağı)."

1) KABİN ÖNERİSİ (hafif eşyalar, ağırlık ≤ LIGHT_MAX_KG)
   Eşya, izinli yönlerinden biriyle bir kabin alanına sığıyorsa o alan önerilir.
   Kabin alanları genel binek araç için yaklaşık değerlerdir (aşağıda); ağır eşyalar
   ani frende tehlikeli olabileceği için kabine önerilmez.

2) TAKAS ÖNERİSİ: bagajdaki hafif bir eşya kabine alınırsa sığmayan eşya bagaja sığıyor mu?
   ("Ayakkabı kutusunu kabine al → vazo bagaja sığar.")
3) ÇIKARMA ÖNERİSİ (yalnızca eşya kabine de konamıyorsa ve takas yoksa)
   Mantıksız öneriler elenir: "mutlaka bagaja" eşyalar ve sığmayan eşyanın 2 katından büyük
   eşyalar çıkarılmaz (küçük bir vazo için bavul çıkarılmaz).
   Bagaja konmuş eşyalardan bir tanesi (gerekirse iki tanesi) çıkarıldığında, sığmayan
   eşya DAHİL geri kalan her şey sığıyor mu? Sığıyorsa bu bir seçenektir.
   Seçenekler çıkarılan hacme göre küçükten büyüğe sıralanır; çıkarılan eşyanın
   kabine konup konamayacağı da belirtilir.
   Her deneme tam bir yerleştirmedir (önce hızlı uç nokta, gerekirse kısa tavlama),
   yani "sığar" denen her şey bütün kurallarla gerçekten sığar.
"""
from __future__ import annotations

import itertools
import time
from dataclasses import dataclass, field
from typing import Sequence

from .local_search import local_search_pack
from .models import Item, PackingResult, Trunk
from .packing import MERITS, Constraints, default_order, extreme_point_pack

LIGHT_MAX_KG = 5.0

# Genel binek araç kabin alanları (cm, genişlik × derinlik × yükseklik) — yaklaşık varsayım
CABIN_SPACES: list[tuple[str, tuple[float, float, float]]] = [
    ("Arka ayak boşluğu", (35, 25, 30)),
    ("Ön yolcu ayak boşluğu", (40, 40, 35)),
    ("Arka koltuk (emniyet kemeriyle sabitleyin)", (120, 45, 55)),
]


@dataclass
class RemovalOption:
    remove_ids: list[str]
    remove_names: list[str]
    removed_volume_l: float
    removed_cabin_place: list[str | None]   # çıkarılan her eşya için kabin yeri (yoksa None)


@dataclass
class Suggestion:
    item_id: str
    item_name: str
    cabin_place: str | None = None
    removals: list[RemovalOption] = field(default_factory=list)


def cabin_place(item: Item) -> str | None:
    """Hafif eşyanın sığdığı en küçük kabin alanı (yoksa None)."""
    if item.weight > LIGHT_MAX_KG:
        return None
    for name, (w, d, h) in CABIN_SPACES:          # küçükten büyüğe
        if any(a <= w and b <= d and c <= h for a, b, c in item.orientations()):
            return name
    return None


def _fits_all(items: Sequence[Item], trunk: Trunk, c: Constraints, sa_iters: int,
              time_limit: float = 10.0) -> bool:
    for merit in MERITS:                            # hızlı deneme (milisaniyeler)
        if not extreme_point_pack(items, trunk, order=default_order(items),
                                  constraints=c, merit=merit).unplaced:
            return True
    return not local_search_pack(items, trunk, constraints=c, time_limit=time_limit, max_iters=sa_iters,
                                 stop_when_all_fit=True).unplaced


def suggest(items: Sequence[Item], trunk: Trunk, result: PackingResult, *,
            constraints: Constraints = Constraints(), time_budget: float = 1.5,
            max_options: int = 3, sa_iters: int = 400) -> list[Suggestion]:
    start = time.perf_counter()
    placed = [p.item for p in result.placements]
    out: list[Suggestion] = []
    for u in result.unplaced:
        s = Suggestion(u.id, u.name, cabin_place=cabin_place(u))

        def try_option(rem: tuple[Item, ...]) -> None:
            rem_ids = {x.id for x in rem}
            rest = [x for x in placed if x.id not in rem_ids] + [u]      # u ve geri kalan her şey sığmalı
            # süre bütçesini aşmasın (H2: plan + öneri < 3 s; 14.12'de 15 eşyada 3,06 s ölçüldü)
            left = max(0.02, time_budget - (time.perf_counter() - start))
            if _fits_all(rest, trunk, constraints, sa_iters, time_limit=left):
                s.removals.append(RemovalOption(
                    [x.id for x in rem], [x.name for x in rem],
                    round(sum(x.volume for x in rem) / 1000, 1),
                    [cabin_place(x) for x in rem]))

        def out_of_budget() -> bool:
            return time.perf_counter() - start > time_budget or len(s.removals) >= max_options

        # Çıkarılabilecek adaylar: "mutlaka bagaja" denenler asla; sığmayan eşyadan çok büyük olanlar da
        # önerilmez (küçük bir vazo için orta bavulu çıkarmak mantıksız).
        movable = [x for x in placed if not x.priority and x.volume <= max(2 * u.volume, 15000)]
        # 1) TAKAS: kabine konabilecek hafif bir eşyayı bagajdan al → u bagaja sığsın
        for x in sorted((x for x in movable if cabin_place(x)), key=lambda x: x.volume):
            if out_of_budget():
                break
            try_option((x,))
        # 2) ÇIKARMA: yalnızca u kabine de konamıyorsa ve takas yoksa (1, gerekirse 2 eşya)
        if s.cabin_place is None and not s.removals:
            for k in (1, 2):
                for rem in sorted(itertools.combinations(movable, k), key=lambda c: sum(x.volume for x in c)):
                    if out_of_budget():
                        break
                    if any(cabin_place(x) for x in rem) and k == 1:
                        continue   # bunlar takas olarak zaten denendi
                    try_option(rem)
                if s.removals:
                    break
        out.append(s)
    return out
