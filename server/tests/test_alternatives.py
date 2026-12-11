"""Alternatif yerleşimler ve kullanıcı yönlendirmesi (9.12)."""
from fastapi.testclient import TestClient

from arca import alternatives as alt
from arca.api import app
from arca.models import Box, Item, Trunk
from arca.packing import Constraints, user_ok
from arca.portfolio import portfolio_pack
from arca.quality import check

T = Trunk("Duster", 100, 66.5, 70.6, ())
SPEC = [("Büyük bavul", 75, 50, 30, 20), ("Orta bavul", 65, 45, 26, 14), ("Spor çantası", 60, 30, 30, 7),
        ("Market kolisi", 40, 30, 30, 8), ("Ayakkabı kutusu", 35, 22, 13, 1), ("Koli", 40, 30, 20, 5)]


def _items(**extra):
    return [Item(str(i), n, w, d, h, kg, **extra.get(str(i), {})) for i, (n, w, d, h, kg) in enumerate(SPEC)]


def test_alternatifler_farkli_ve_ayni_derecede_iyi():
    items = _items()
    pool = []
    best = portfolio_pack(items, T, time_limit=0.6, polish_time=0.2, workers=1, collect=pool)
    cands = alt.candidates(items, T, Constraints(), pool, budget=0.4)
    alts = alt.pick(best, cands, items, T, k=2)
    assert alts, "en az bir farklı plan bulunmalı"
    for label, r in alts:
        assert label in ("Daha dengeli", "Daha az üst üste", "Öncelikliler önde", "Farklı yerleşim")
        assert len(r.placements) >= len(best.placements)
        assert not check(r, T).violations
        assert alt.visible_difference(alt._centers(r), alt._centers(best), T.W) >= alt.MIN_DIFF_CM


def test_bolge_yonlendirmesi_uygulanir():
    # "Market kolisi daha öne": merkezi en az 45 cm ileride (y) olsun
    items = _items(**{"3": {"zone": (("y", 45.0, 1e9),)}})[1:]      # büyük bavulsuz: hepsi sığar
    r = portfolio_pack(items, T, time_limit=0.6, polish_time=0.2, workers=1)
    assert not r.unplaced
    p = next(p for p in r.placements if p.item.name == "Market kolisi")
    assert p.box.y + p.box.dy / 2 >= 45 - 1e-6
    assert not check(r, T).violations


def test_bu_konuma_koyma():
    old = Box(0, 0, 0, 40, 30, 30)
    it = Item("x", "Koli", 40, 30, 30, 8, avoid=(old,))
    assert not user_ok(Box(0, 0, 0, 40, 30, 30), it)
    assert user_ok(Box(60, 0, 0, 40, 30, 30), it)


def test_oncekine_en_yakin_plan_secilir():
    items = _items()
    pool = []
    best = portfolio_pack(items, T, time_limit=0.6, polish_time=0.2, workers=1, collect=pool)
    cands = alt.candidates(items, T, Constraints(), pool, budget=0.3)
    prev = alt._centers(best)
    assert alt.displacement(alt._centers(alt.closest_to_previous(best, cands, prev)), prev) == 0


def test_api_alternatif_ve_kabin(monkeypatch):
    monkeypatch.setenv("ARCA_NO_LOG", "1")
    c = TestClient(app)
    body = {"trunk": {"name": "Duster", "W": 100, "D": 66.5, "H": 70.6, "obstacles": []},
            "items": [{"id": str(i), "name": n, "w": w, "d": d, "h": h, "weight": kg}
                      for i, (n, w, d, h, kg) in enumerate(SPEC)],
            "time_limit": 0.6, "alternatives": 2}
    body["items"][4]["cabin"] = True
    r = c.post("/pack", json=body).json()
    assert [x["item_name"] for x in r["cabin"]] == ["Ayakkabı kutusu"]
    assert all(p["name"] != "Ayakkabı kutusu" for p in r["placements"])
    assert isinstance(r["alternatives"], list)
    for a in r["alternatives"]:
        assert a["label"] and len(a["placements"]) >= len(r["placements"])


def test_onarim_diger_esyalari_yerinde_tutar():
    items = _items()[1:]                                   # hepsi sığar
    best = portfolio_pack(items, T, time_limit=0.6, polish_time=0.2, workers=1)
    prev = {p.item.id: (p.box, p.step) for p in best.placements}
    # Ayakkabı kutusu "bu konuma koyma"
    target = next(p for p in best.placements if p.item.name == "Ayakkabı kutusu")
    guided = [Item(it.id, it.name, it.w, it.d, it.h, it.weight, avoid=(target.box,)) if it.id == target.item.id else it
              for it in items]
    reps = alt.repair_from_previous(guided, T, Constraints(), prev, {target.item.id})
    ok = [r for r in reps if len(r.placements) == len(items) and not check(r, T).violations]
    assert ok, "onarım tüm eşyaları kurallara uyarak yerleştirmeli"
    r = ok[0]
    old = alt._centers(best)
    new = alt._centers(r)
    moved = [i for i in old if i != target.item.id and sum((a - b) ** 2 for a, b in zip(old[i], new[i])) ** 0.5 > 1]
    assert len(moved) <= 1                                 # en fazla üstündeki eşya da yer değiştirir


def test_yonlendirilen_esya_disari_atilmaz(monkeypatch):
    # sıkışık bagaj: yönlendirilen eşya yerine daha büyük bir eşya sığdırılmamalı
    monkeypatch.setenv("ARCA_NO_LOG", "1")
    c = TestClient(app)
    items = [{"id": str(i), "name": n, "w": w, "d": d, "h": h, "weight": kg} for i, (n, w, d, h, kg) in enumerate(SPEC)]
    items.append({"id": "x", "name": "Ek koli", "w": 40, "d": 30, "h": 30, "weight": 6})
    body = {"trunk": {"name": "Duster", "W": 100, "D": 66.5, "H": 70.6, "obstacles": []}, "items": items, "time_limit": 0.6}
    r = c.post("/pack", json=body).json()
    placed = {p["item_id"]: p for p in r["placements"]}
    p = placed.get("3")                                         # Market kolisi
    if p is None:
        return
    items[3]["avoid"] = [[p["x"], p["y"], p["z"], p["dx"], p["dy"], p["dz"]]]
    r2 = c.post("/pack", json=body).json()
    assert "3" in {q["item_id"] for q in r2["placements"]} or len(r2["placements"]) < len(r["placements"])
