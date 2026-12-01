"""Kırılgan eşyanın üstü tamamen boş kalmalı (2.12): değmese bile yukarısına eşya konmaz."""
from arca.models import Box, Item, Trunk
from arca.models import Placement
from arca.packing import Constraints, is_valid_position
from arca.portfolio import portfolio_pack
from arca.quality import check

T = Trunk("Duster", 100, 66.5, 70.6, ())


def _item(i, name, w, d, h, kg, fragile=False, soft=False):
    return Item(str(i), name, w, d, h, kg, fragile, False, False, soft)


def test_kirilganin_yukarisina_bosluklu_da_konmaz():
    laptop = _item(0, "Laptop çantası", 42, 30, 8, 3, fragile=True, soft=True)
    bavul = _item(1, "Bavul", 42, 30, 30, 10)
    yan = _item(2, "Kutu", 30, 30, 30, 5)
    placed = [Placement(laptop, Box(0, 0, 0, 42, 30, 8), 1), Placement(yan, Box(42, 0, 0, 30, 30, 30), 2)]
    c = Constraints()
    # laptopa değmiyor (z = 30), ama yarısı laptopun yukarısında → olmaz
    assert not is_valid_position(Box(21, 0, 30, 42, 30, 30), bavul, T, placed, c)
    # laptopun yukarısında değil → olur
    assert is_valid_position(Box(42, 0, 30, 30, 30, 30), bavul, T, placed, c)


def test_ornek_set_kirilganlarin_ustu_bos():
    spec = [("Büyük bavul", 75, 50, 30, 20, 0, 0), ("Orta bavul", 65, 45, 26, 14, 0, 0),
            ("Spor çantası", 60, 30, 30, 7, 0, 1), ("Sırt çantası", 45, 30, 20, 5, 0, 1),
            ("Cam eşya kolisi", 30, 20, 30, 6, 1, 0), ("Laptop çantası", 42, 30, 8, 3, 1, 1),
            ("Ayakkabı kutusu", 35, 22, 13, 1, 0, 0), ("Market kolisi", 40, 30, 30, 8, 0, 0)]
    items = [_item(i, n, w, d, h, kg, bool(f), bool(s)) for i, (n, w, d, h, kg, f, s) in enumerate(spec)]
    r = portfolio_pack(items, T, time_limit=1.0, polish_time=0.3, workers=2)
    rep = check(r, T)
    assert not [v for v in rep.violations if v.startswith("kirilgan")], rep.violations
