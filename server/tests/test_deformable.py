"""Şekil alabilen eşya (11.12): poşet, yorgan… sert eşyanın yerini almaz; son boşluklara hacmi korunarak girer."""
from fastapi.testclient import TestClient

from arca.api import app
from arca.models import Item, Trunk
from arca.portfolio import portfolio_pack
from arca.quality import check


def _poset(**kw):
    return Item("p", "Market poşeti", 40, 25, 30, 3, soft=True, deformable=True, **kw)


def test_bicimler_hacmi_korur():
    it = _poset()
    vs = it.shape_variants()
    tam = [v for v in vs if not it.is_squeezed(*v)]
    bastirilmis = [v for v in vs if it.is_squeezed(*v)]
    assert len(tam) >= 8 and bastirilmis          # 15.12: yassı biçimlerin bastırılmış hâlleri de var
    for v in tam:
        assert abs(v[0] * v[1] * v[2] / it.volume - 1) < 0.02
        assert it.is_reshaped(*v)
    for v in bastirilmis:                        # poşet tam dolu değildir: en çok %30 bastırılır
        assert 0.68 <= v[0] * v[1] * v[2] / it.volume < 0.97
    assert not it.is_reshaped(40, 25, 30) and not it.is_reshaped(25, 30, 40)


def test_bosluk_doldurma_bosluga_uyar():
    """Arama dışarıda bıraktıysa poşet kalan boşluğun biçiminde konur (15.12)."""
    from arca.deform_fill import fill_deformables
    from arca.models import Box, Placement, PackingResult
    T = Trunk("Deneme", 60, 50, 40, ())
    koli = Item("k", "Koli", 60, 50, 22, 8)
    poset = _poset()
    r = PackingResult(placements=[Placement(koli, Box(0, 0, 0, 60, 50, 22), 1)], unplaced=[poset])
    r2 = fill_deformables(r, [koli, poset], T)
    assert not r2.unplaced and len(r2.placements) == 2
    b = r2.placements[1].box
    assert b.z == 22 and b.dz <= 18 and min(b.dx, b.dy, b.dz) >= 10
    assert b.volume >= 0.6 * poset.volume
    assert not check(r2, T).violations


def test_sert_esyanin_yerini_almaz():
    # bagaja yalnız biri sığar; poşet daha büyük (84 L > 75 L) ama sert koli dışarıda kalmamalı
    T = Trunk("Dar", 60, 50, 30, ())
    koli = Item("k", "Koli", 60, 50, 25, 8)
    poset = Item("p", "Büyük poşet", 60, 50, 28, 4, soft=True, deformable=True)
    r = portfolio_pack([koli, poset], T, time_limit=0.5, polish_time=0.1, workers=1)
    assert "Koli" in [p.item.name for p in r.placements]


def test_bosluga_sekil_alarak_girer():
    # 40 cm'lik bagajda 22 cm'lik koli → üstte 60×50×18'lik boşluk. 40×25×30'luk poşet ancak yassılaşarak girer.
    T = Trunk("Deneme", 60, 50, 40, ())
    koli = Item("k", "Koli", 60, 50, 22, 8)
    sert = Item("p", "Market poşeti", 40, 25, 30, 3, soft=True)            # şekil almıyor
    esnek = _poset()
    r1 = portfolio_pack([koli, sert], T, time_limit=0.5, polish_time=0.1, workers=1)
    r2 = portfolio_pack([koli, esnek], T, time_limit=0.5, polish_time=0.1, workers=1)
    assert len(r1.placements) == 1 and len(r2.placements) == 2
    assert not check(r2, T).violations
    p = next(p for p in r2.placements if p.item.deformable)
    assert p.item.is_reshaped(p.box.dx, p.box.dy, p.box.dz)


def test_api_sekil_bayragi(monkeypatch):
    monkeypatch.setenv("ARCA_NO_LOG", "1")
    c = TestClient(app)
    body = {"trunk": {"name": "Deneme", "W": 60, "D": 50, "H": 40, "obstacles": []},
            "items": [{"id": "k", "name": "Koli", "w": 60, "d": 50, "h": 22, "weight": 8},
                      {"id": "p", "name": "Market poşeti", "w": 40, "d": 25, "h": 30, "weight": 3, "soft": True,
                       "deformable": True}], "time_limit": 0.5}
    r = c.post("/pack", json=body).json()
    p = next(p for p in r["placements"] if p["item_id"] == "p")
    assert p["reshaped"] and not p["squeezed"]
