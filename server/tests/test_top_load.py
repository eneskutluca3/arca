"""Kırılganın üstüne ne konabilir (3.12): none (hiçbir şey) / light (yalnız hafif) / any (her şey)."""
from arca.models import Box, Item, Placement, Trunk
from arca.packing import Constraints, is_valid_position
from arca.portfolio import portfolio_pack
from arca.quality import check


def _item(i, name, w, d, h, kg, fragile=False, soft=False, top_load=""):
    return Item(str(i), name, w, d, h, kg, fragile, False, False, soft, top_load)


def test_can_carry():
    mont = _item(1, "Mont", 40, 30, 15, 1, soft=True)
    bavul = _item(2, "Bavul", 40, 30, 30, 12)
    poset = _item(3, "Poşet", 30, 20, 20, 0, soft=True)          # ağırlığı girilmemiş ama yumuşak → hafif
    koli = _item(4, "Koli", 50, 40, 40, 0)                        # ağırlığı bilinmiyor, büyük ve sert → hafif değil
    for tl, exp in (("", (False, False, False, False)), ("none", (False, False, False, False)),
                    ("light", (True, False, True, False)), ("any", (True, True, True, True))):
        lap = _item(0, "Laptop", 42, 30, 8, 3, fragile=True, top_load=tl)
        assert tuple(lap.can_carry(o) for o in (mont, bavul, poset, koli)) == exp, tl
    assert _item(9, "Kutu", 10, 10, 10, 1).can_carry(bavul)       # kırılgan değilse kısıt yok


def test_hafif_izinli_kirilganin_ustune_mont_konur_bavul_konmaz():
    T = Trunk("Deneme", 100, 66.5, 70.6, ())
    lap = _item(0, "Laptop", 42, 30, 8, 3, fragile=True, top_load="light")
    placed = [Placement(lap, Box(0, 0, 0, 42, 30, 8), 1)]
    c = Constraints()
    assert is_valid_position(Box(0, 0, 8, 42, 30, 15), _item(1, "Mont", 42, 30, 15, 1, soft=True), T, placed, c)
    assert not is_valid_position(Box(0, 0, 8, 42, 30, 30), _item(2, "Bavul", 42, 30, 30, 12), T, placed, c)


def test_hafif_izni_yer_kazandirir():
    # Yalnız iki kat sığan dar bagaj: kırılgan laptop tabanda, mont ancak onun üstüne sığar.
    T = Trunk("Dar", 50, 40, 30, ())
    for tl, sigan in (("none", 1), ("light", 2)):
        items = [_item(0, "Laptop", 50, 40, 6, 2, fragile=True, top_load=tl),
                 _item(1, "Mont", 50, 40, 20, 1, soft=True)]
        r = portfolio_pack(items, T, time_limit=0.5, polish_time=0.1, workers=1)
        assert len(r.placements) == sigan, (tl, [p.item.name for p in r.placements])
        assert not check(r, T).violations


def test_hafif_izni_agir_esyaya_izin_vermez():
    T = Trunk("Dar", 50, 40, 30, ())
    items = [_item(0, "Laptop", 50, 40, 6, 2, fragile=True, top_load="light"),
             _item(1, "Koli", 50, 40, 20, 10)]
    r = portfolio_pack(items, T, time_limit=0.5, polish_time=0.1, workers=1)
    assert not check(r, T).violations
    # ikisi de sığarsa ağır koli altta, laptop üstte olmalı (koli laptopun yukarısına konamaz)
    z = {p.item.name: p.box.z for p in r.placements}
    if len(z) == 2:
        assert z["Laptop"] > z["Koli"]
