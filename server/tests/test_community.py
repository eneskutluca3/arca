"""Topluluk araç listesi (3.12): paylaşırken otomatik kontrol, aynı aracın tekrar eklenmemesi, topluluk onayı
ve "ölçü yanlış" bildirimi."""
import os
import tempfile

import pytest
from fastapi.testclient import TestClient

from arca.api import app

EGEA = {"marka": "Fiat", "model": "Egea Cross", "kasa": "suv", "yillar": "2021-",
        "uzunluk": 85, "genislik_dar": 98, "yukseklik": 48, "olcum": "kamera", "cihaz": "A"}


@pytest.fixture
def c(monkeypatch):
    with tempfile.TemporaryDirectory() as d:
        monkeypatch.setenv("ARCA_COMMUNITY_PATH", os.path.join(d, "c.json"))
        yield TestClient(app)


def test_paylas_ve_listele(c):
    assert c.get("/vehicles/community").json() == []
    r = c.post("/vehicles/community", json=EGEA).json()
    assert r["new"] and r["vehicle"]["id"].startswith("community-fiat-egea-cross")
    assert r["vehicle"]["durum"] == "dogrulanmadi" and "olusturan" not in r["vehicle"]   # cihaz kimliği dışarı verilmez
    # aynı cihaz, neredeyse aynı ölçü → yeni kayıt yok, onay da yok
    r2 = c.post("/vehicles/community", json={**EGEA, "uzunluk": 85.5}).json()
    assert not r2["new"] and r2["vehicle"]["durum"] == "dogrulanmadi"
    assert len(c.get("/vehicles/community").json()) == 1


def test_gecersiz_olcu_reddedilir(c):
    assert c.post("/vehicles/community", json={**EGEA, "uzunluk": 5}).status_code == 422
    assert c.post("/vehicles/community", json={**EGEA, "kasa": "uçak"}).status_code == 422
    # kasa tipine göre makul değil: sedanda 90 cm yükseklik
    r = c.post("/vehicles/community", json={**EGEA, "kasa": "sedan", "yukseklik": 90})
    assert r.status_code == 422 and "Sedan" in r.json()["detail"]


def test_dayanak_gerekli(c):
    # elle girilmiş ve üretici hacmi yok → herkese açık paylaşılamaz
    r = c.post("/vehicles/community", json={**EGEA, "olcum": "elle"})
    assert r.status_code == 422 and "kamerayla" in r.json()["detail"]
    # üretici hacmi verilirse olur
    assert c.post("/vehicles/community", json={**EGEA, "olcum": "elle", "hacim": 520}).status_code == 200


def test_tutarsizlik_uyarisi_sorulur(c):
    r = c.post("/vehicles/community", json={**EGEA, "hacim": 1500})      # kutu ~400 L, hacim 1500 L
    assert r.status_code == 409 and r.json()["detail"]["uyarilar"]
    r = c.post("/vehicles/community", json={**EGEA, "hacim": 1500, "uyarilari_kabul": True})
    assert r.status_code == 200 and r.json()["vehicle"]["uyarilar"]


def test_veritabaniyla_karsilastirma(c):
    # veritabanındaki Duster 100 × 66,5 × 70,6 cm; çok farklı ölçü → uyarı
    duster = {"marka": "Dacia", "model": "Duster", "kasa": "suv", "uzunluk": 66, "genislik_dar": 100,
              "yukseklik": 45, "olcum": "kamera", "cihaz": "A"}
    r = c.post("/vehicles/community", json=duster)
    assert r.status_code == 409 and "Veritabanındaki" in r.json()["detail"]["uyarilar"][0]
    assert c.post("/vehicles/community", json={**duster, "yukseklik": 70}).status_code == 200


def test_baska_kullanici_onaylar(c):
    vid = c.post("/vehicles/community", json=EGEA).json()["vehicle"]["id"]
    # kendi aracını onaylayamaz
    assert c.post(f"/vehicles/community/{vid}/onayla", json={"cihaz": "A"}).status_code == 409
    # ölçüleri tutmayan onay reddedilir
    assert c.post(f"/vehicles/community/{vid}/onayla", json={"cihaz": "B", "yukseklik": 60}).status_code == 422
    r = c.post(f"/vehicles/community/{vid}/onayla", json={"cihaz": "B", "yukseklik": 49}).json()
    assert r["durum"] == "dogrulandi" and r["onay"] == 1


def test_ayni_araci_baskasi_paylasirsa_onay_sayilir(c):
    c.post("/vehicles/community", json=EGEA)
    r = c.post("/vehicles/community", json={**EGEA, "cihaz": "B", "yukseklik": 50}).json()
    assert not r["new"] and r["vehicle"]["durum"] == "dogrulandi"


def test_yanlis_bildirimi_gizler(c):
    vid = c.post("/vehicles/community", json=EGEA).json()["vehicle"]["id"]
    for k, cihaz in enumerate(["B", "C", "D"]):
        r = c.post(f"/vehicles/community/{vid}/sikayet", json={"cihaz": cihaz}).json()
    assert r["gizli"]
    assert c.get("/vehicles/community").json() == []


def test_en_genis_yer(c):
    r = c.post("/vehicles/community", json={**EGEA, "genislik_max": 118}).json()
    assert r["vehicle"]["genislik_max"] == 118
    assert c.post("/vehicles/community", json={**EGEA, "model": "X", "genislik_max": 90}).status_code == 422
