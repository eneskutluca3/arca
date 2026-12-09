"""Alternatif yerleşimler ve kullanıcı yönlendirmesiyle yeniden planlama (9.12).

Kullanıcı "bu yerleşimi beğenmedim" diyebilsin: en iyi plana ek olarak, AYNI SAYIDA eşyayı (neredeyse aynı
hacimle) sığdıran ama belirgin biçimde FARKLI duran 1–2 plan sunulur; her birinin neden farklı olduğu etiketlenir:
  - "Daha dengeli"     : ağırlar daha alçakta ve sağ-sol ağırlık dengesi daha iyi
  - "Öncelikliler önde": "kapağa yakın" / öncelikli eşyalar ağız tarafına daha yakın
  - "Daha az üst üste" : (öncelikli eşya yoksa) daha az eşya başka eşyanın üstünde → boşaltması kolay
Aday havuzu: portföydeki yöntemlerin sonuçları + kısa sürede hızlı EMS/uç nokta denemeleri (farklı sıra ve kip).

Kullanıcı bir eşyanın yerini beğenmeyip yönlendirdiğinde (Item.zone / Item.avoid) yeniden planlanır; eşit derecede
iyi adaylar arasında ÖNCEKİ PLANA EN ÇOK BENZEYEN seçilir: diğer eşyalar mümkün olduğunca yerinde kalır.
"""
from __future__ import annotations

import random
import time
from typing import Sequence

from .ems import EMS_MODES, ems_pack
from .models import Box, Item, PackingResult, Placement, Trunk
from .packing import MERITS, Constraints, default_order, extreme_point_pack, is_valid_position
from .quality import check

MIN_DIFF_CM = 10.0       # iki plan "farklı" sayılsın diye eşyaların ortalama yer değişimi
VOLUME_TOL = 0.95        # alternatif, en iyi planın yerleştirdiği hacmin en az %95'ini yerleştirmeli (bastırılan yumuşak eşya hacmi biraz düşürür)


def candidates(items: Sequence[Item], trunk: Trunk, constraints: Constraints, seeds: Sequence[PackingResult],
               budget: float = 0.35, seed: int = 0) -> list[PackingResult]:
    """Aday havuzu: verilen sonuçlar + bütçe boyunca hızlı kod çözücü denemeleri (sıra küçük karıştırmalarla)."""
    out = [r for r in seeds if r is not None]
    rng = random.Random(seed)
    base = default_order(items)
    t0 = time.perf_counter()
    k = 0
    while time.perf_counter() - t0 < budget:
        order = list(base)
        for _ in range(rng.randint(1, max(1, len(order)))):          # birkaç rastgele komşu yer değiştirme
            if len(order) > 1:
                i = rng.randrange(len(order) - 1)
                order[i], order[i + 1] = order[i + 1], order[i]
        if k % 5 == 4:
            rng.shuffle(order)                                          # ara sıra tamamen farklı bir sıra
        if k % 3 == 2:
            r = extreme_point_pack(items, trunk, order=order, constraints=constraints, merit=MERITS[k % len(MERITS)])
        else:
            r = ems_pack(items, trunk, order=order, constraints=constraints, mode=EMS_MODES[k % len(EMS_MODES)])
        out.append(r)
        k += 1
    return out


def repair_from_previous(items: Sequence[Item], trunk: Trunk, constraints: Constraints,
                         previous: dict[str, tuple[Box, int]], moved_ids: set[str]) -> list[PackingResult]:
    """Önceki planı mümkün olduğunca koruyan adaylar: yönlendirilen eşyalar dışındaki eşyalar eski yerlerinde
    (yükleme sırasıyla yeniden denetlenerek; örn. üstünde durduğu eşya taşındıysa desteği kalmayan eşya da yeniden
    yerleştirilir), kalanlar onların etrafındaki boşluklara EMS ile konur."""
    by_id = {it.id: it for it in items}
    kept: list[Placement] = []
    for iid, (box, _) in sorted(previous.items(), key=lambda kv: kv[1][1]):
        it = by_id.get(iid)
        if it is None or iid in moved_ids:
            continue
        if is_valid_position(box, it, trunk, kept, constraints):
            kept.append(Placement(it, box, step=len(kept) + 1))
    kept_ids = {p.item.id for p in kept}
    rest = [it for it in default_order(items) if it.id not in kept_ids]
    rest.sort(key=lambda it: it.id not in moved_ids)            # yönlendirilen eşya önce yerleşsin
    out = []
    for mode in EMS_MODES:
        out.append(ems_pack(items, trunk, order=[p.item for p in kept] + rest, constraints=constraints,
                            mode=mode, start=kept))
    return out


def _centers(r: PackingResult) -> dict[str, tuple[float, float, float]]:
    return {p.item.id: (p.box.x + p.box.dx / 2, p.box.y + p.box.dy / 2, p.box.z + p.box.dz / 2) for p in r.placements}


def displacement(a: dict[str, tuple[float, float, float]], b: dict[str, tuple[float, float, float]]) -> float:
    """İki plan arasında eşyaların ortalama yer değişimi (cm). Birinde olup ötekinde olmayan eşya 100 cm sayılır."""
    ids = set(a) | set(b)
    if not ids:
        return 0.0
    tot = 0.0
    for i in ids:
        if i in a and i in b:
            tot += sum((p - q) ** 2 for p, q in zip(a[i], b[i])) ** 0.5
        else:
            tot += 100.0
    return tot / len(ids)


def _as_good(r: PackingResult, ref: PackingResult) -> bool:
    return (len(r.placements) >= len(ref.placements)
            and r.placed_volume >= VOLUME_TOL * ref.placed_volume
            and not any(p.item.priority for p in ref.placements if p.item.id not in {q.item.id for q in r.placements}))


def closest_to_previous(best: PackingResult, cands: Sequence[PackingResult],
                        previous: dict[str, tuple[float, float, float]]) -> PackingResult:
    """En iyi plan kadar iyi adaylar arasında öncekine en çok benzeyeni (diğer eşyalar yerinde kalsın)."""
    good = [r for r in cands if _as_good(r, best)] or [best]
    return min(good, key=lambda r: displacement(_centers(r), previous))


def _balance(r: PackingResult, trunk: Trunk) -> float:
    rep = check(r, trunk)
    w = [max(p.item.weight, 0.001) for p in r.placements]
    if not w:
        return 0.0
    cx = sum(wi * (p.box.x + p.box.dx / 2) for wi, p in zip(w, r.placements)) / sum(w)
    return rep.agir_alcak - 0.5 * abs(cx - trunk.W / 2) / (trunk.W / 2)


def _front_score(r: PackingResult, trunk: Trunk) -> float:
    key = [p for p in r.placements if p.item.access or p.item.priority]
    return sum((p.box.y + p.box.dy) / trunk.D for p in key) / len(key) if key else 0.0


def _flatness(r: PackingResult) -> float:
    tot = sum(p.box.volume for p in r.placements) or 1.0
    return -sum(p.box.volume for p in r.placements if p.box.z > 0.5) / tot


def _mirror(c: dict[str, tuple[float, float, float]], W: float) -> dict[str, tuple[float, float, float]]:
    return {k: (W - x, y, z) for k, (x, y, z) in c.items()}


def visible_difference(a: dict, b: dict, W: float) -> float:
    """Kullanıcının göreceği fark: sağ-sol aynası "farklı plan" sayılmaz."""
    return min(displacement(a, b), displacement(_mirror(a, W), b))


def pick(best: PackingResult, cands: Sequence[PackingResult], items: Sequence[Item], trunk: Trunk,
         k: int = 2) -> list[tuple[str, PackingResult]]:
    """En iyi plana ek olarak en fazla k FARKLI ve aynı derecede iyi plan (etiketiyle).
    Her ölçüt için (dengelilik, öncelikliler önde / az üst üste) gösterilenlerden belirgin farklı adaylar arasında
    o ölçütte en iyi olan seçilir. En iyi plandan o açıdan gerçekten iyiyse ölçütün adıyla, değilse
    "Farklı yerleşim" diye etiketlenir."""
    if k <= 0:
        return []
    clean = [r for r in cands if _as_good(r, best) and not check(r, trunk).violations]
    has_key = any(it.access or it.priority for it in items)
    criteria = [("Daha dengeli", lambda r: _balance(r, trunk))]
    criteria.append(("Öncelikliler önde", lambda r: _front_score(r, trunk)) if has_key
                    else ("Daha az üst üste", _flatness))
    chosen: list[tuple[str, PackingResult]] = []
    shown = [_centers(best)]
    W = trunk.W
    for label, score in criteria:
        if len(chosen) >= k:
            break
        base = score(best)
        pool = [(r, _centers(r)) for r in clean]
        pool = [(r, c) for r, c in pool if all(visible_difference(c, s, W) >= MIN_DIFF_CM for s in shown)]
        if not pool:
            continue
        r, c = max(pool, key=lambda rc: (round(score(rc[0]), 4), rc[0].placed_volume))
        chosen.append((label if score(r) > base + 1e-3 else "Farklı yerleşim", r))
        shown.append(c)
    return chosen
