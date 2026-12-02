"""Topluluk araç listesi: ekleme, doğrulama, aynı aracın tekrar eklenmemesi (3.12)."""
import os
import tempfile

from fastapi.testclient import TestClient

from arca.api import app


def test_paylas_ve_listele(monkeypatch):
    with tempfile.TemporaryDirectory() as d:
        monkeypatch.setenv("ARCA_COMMUNITY_PATH", os.path.join(d, "c.json"))
        c = TestClient(app)
        assert c.get("/vehicles/community").json() == []
        v = {"marka": "Fiat", "model": "Egea Cross", "kasa": "suv", "yillar": "2021-",
             "uzunluk": 85, "genislik_dar": 98, "yukseklik": 48}
        r = c.post("/vehicles/community", json=v).json()
        assert r["new"] and r["vehicle"]["id"].startswith("community-fiat-egea-cross")
        # aynı araç neredeyse aynı ölçülerle → yeni kayıt açılmaz
        r2 = c.post("/vehicles/community", json={**v, "uzunluk": 85.5}).json()
        assert not r2["new"]
        assert len(c.get("/vehicles/community").json()) == 1


def test_gecersiz_olcu_reddedilir(monkeypatch):
    with tempfile.TemporaryDirectory() as d:
        monkeypatch.setenv("ARCA_COMMUNITY_PATH", os.path.join(d, "c.json"))
        c = TestClient(app)
        bad = {"marka": "X", "model": "Y", "kasa": "suv", "uzunluk": 5, "genislik_dar": 98, "yukseklik": 48}
        assert c.post("/vehicles/community", json=bad).status_code == 422
        assert c.post("/vehicles/community", json={**bad, "uzunluk": 80, "kasa": "uçak"}).status_code == 422
