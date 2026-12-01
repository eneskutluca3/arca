"""İnce kırılgan eşya (laptop çantası) yalnız düz yatar; dik konup araya sıkıştırılmaz (2.12)."""
from arca.models import Item, Trunk
from arca.portfolio import portfolio_pack
from arca.quality import check


def test_laptop_yalniz_duz_yatar():
    it = Item("l", "Laptop çantası", 42, 30, 8, 3, fragile=True, soft=True)
    assert it.lies_flat
    assert all(o[2] == 8 for o in it.orientations())
    vazo = Item("v", "Cam vazo kutusu", 30, 30, 30, 3, fragile=True)
    assert not vazo.lies_flat and len(vazo.orientations()) == 1


def test_iki_laptop_ile_plan_duz_ve_ustu_bos():
    T = Trunk("Qashqai", 110, 87, 49, ())
    spec = [("Büyük bavul", 70, 45, 28, 18, 0, 0, 0), ("Orta bavul", 60, 40, 25, 12, 0, 0, 0),
            ("Sırt çantası", 45, 30, 20, 6, 0, 1, 0), ("Su kasası", 40, 27, 30, 12, 0, 0, 1),
            ("Cam vazo kutusu", 30, 30, 30, 3, 1, 0, 0), ("Laptop çantası", 42, 30, 8, 3, 1, 1, 0),
            ("Laptop çantası 2", 40, 28, 7, 2, 1, 1, 0), ("Ayakkabı kutusu", 35, 22, 13, 1, 0, 0, 0),
            ("Market kolisi", 40, 30, 30, 8, 0, 0, 0), ("Spor çantası", 60, 30, 30, 7, 0, 1, 0)]
    items = [Item(str(i), n, w, d, h, kg, bool(f), bool(u), False, bool(s))
             for i, (n, w, d, h, kg, f, s, u) in enumerate(spec)]
    r = portfolio_pack(items, T, time_limit=1.5, polish_time=0.3, workers=2)
    for p in r.placements:
        if p.item.name.startswith("Laptop"):
            assert p.box.dz <= 8 + 1e-6, (p.item.name, p.box)
    rep = check(r, T)
    assert not [v for v in rep.violations if v.startswith("kirilgan")], rep.violations
