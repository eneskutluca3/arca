"""Kapağa yakın eşya (3.12): bagaj açılınca hiçbir şey kaldırmadan alınabilmeli — önü ve üstü boş."""
from arca.models import Box, Item, Placement, Trunk
from arca.packing import Constraints, is_valid_position
from arca.portfolio import portfolio_pack
from arca.quality import check

T = Trunk("Duster", 100, 66.5, 70.6, ())


def _item(i, name, w, d, h, kg, access=False, soft=False):
    return Item(str(i), name, w, d, h, kg, False, False, False, soft, "", access)


def test_onune_ve_ustune_konmaz():
    sirt = _item(0, "Sırt çantası", 45, 30, 20, 5, access=True, soft=True)
    kutu = _item(1, "Kutu", 40, 30, 20, 4)
    placed = [Placement(sirt, Box(0, 0, 0, 45, 30, 20), 1)]
    c = Constraints()
    assert not is_valid_position(Box(0, 30, 0, 40, 30, 20), kutu, T, placed, c)    # tam önünde
    assert not is_valid_position(Box(0, 0, 20, 40, 30, 20), kutu, T, placed, c)    # üstünde
    assert is_valid_position(Box(50, 0, 0, 40, 30, 20), kutu, T, placed, c)        # yanında


def test_ornek_set_erisilebilir():
    spec = [("Büyük bavul", 75, 50, 30, 20, 0), ("Orta bavul", 65, 45, 26, 14, 0),
            ("Sırt çantası", 45, 30, 20, 5, 1), ("Market kolisi", 40, 30, 30, 8, 0),
            ("Ayakkabı kutusu", 35, 22, 13, 1, 0), ("Market kolisi", 40, 30, 30, 8, 0)]
    items = [_item(i, n, w, d, h, kg, bool(a), soft=(n == "Sırt çantası")) for i, (n, w, d, h, kg, a) in enumerate(spec)]
    r = portfolio_pack(items, T, time_limit=1.0, polish_time=0.3, workers=2)
    rep = check(r, T)
    assert not rep.violations, rep.violations
    assert "Sırt çantası" in [p.item.name for p in r.placements]
