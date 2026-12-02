"""Topluluk araç listesi (3.12).

Kullanıcı kendi aracını önce yalnız telefonuna kaydeder; isterse "Herkesle paylaş" der ve araç bu
listeye eklenir. Servise bağlanan tüm uygulamalar listeyi görür (araç seçme ekranında "Topluluk araçları").
Kayıtlar data/community_vehicles.json dosyasında tutulur (ARCA_COMMUNITY_PATH ile değiştirilebilir).
Doğrulanmış (gömülü) veritabanına almak bakımcının işidir: kayıt data/vehicles.csv'ye elle taşınır.
"""
from __future__ import annotations

import json
import os
import re
import threading
import time
import unicodedata
from pathlib import Path

_LOCK = threading.Lock()
KASALAR = {"hatchback", "sedan", "suv", "station", "mpv"}
LIMITS = {"genislik_dar": (40, 200), "uzunluk": (30, 250), "yukseklik": (20, 150)}


def store_path() -> Path:
    env = os.environ.get("ARCA_COMMUNITY_PATH")
    if env:
        return Path(env)
    return Path(__file__).resolve().parents[2] / "data" / "community_vehicles.json"


def _slug(s: str) -> str:
    s = unicodedata.normalize("NFKD", s.replace("ı", "i").replace("İ", "i")).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-") or "arac"


def load() -> list[dict]:
    p = store_path()
    if not p.exists():
        return []
    try:
        return json.loads(p.read_text(encoding="utf-8"))
    except (json.JSONDecodeError, OSError):
        return []


def _save(rows: list[dict]) -> None:
    p = store_path()
    p.parent.mkdir(parents=True, exist_ok=True)
    tmp = p.with_suffix(".tmp")
    tmp.write_text(json.dumps(rows, ensure_ascii=False, indent=1), encoding="utf-8")
    tmp.replace(p)


def validate(v: dict) -> str | None:
    """Hata yoksa None, varsa kısa açıklama."""
    if not str(v.get("marka", "")).strip() or not str(v.get("model", "")).strip():
        return "marka ve model gerekli"
    if v.get("kasa") not in KASALAR:
        return "kasa tipi geçersiz"
    for k, (lo, hi) in LIMITS.items():
        x = v.get(k)
        if not isinstance(x, (int, float)) or not lo <= x <= hi:
            return f"{k} {lo}-{hi} cm arasında olmalı"
    return None


def add(v: dict) -> tuple[dict, bool]:
    """Aracı ekler. Aynı araç (marka, model, kasa, yıl) neredeyse aynı ölçülerle zaten varsa onu döndürür.
    Dönüş: (kayıt, yeni_mi)."""
    rec = {
        "marka": str(v["marka"]).strip(), "model": str(v["model"]).strip(), "kasa": v["kasa"],
        "yillar": str(v.get("yillar") or "").strip(),
        "uzunluk": round(float(v["uzunluk"]), 1), "genislik_dar": round(float(v["genislik_dar"]), 1),
        "yukseklik": round(float(v["yukseklik"]), 1),
        "yukseklik_tanimi": v.get("yukseklik_tanimi") if v.get("yukseklik_tanimi") in ("raf_alti", "bagaj_agzi") else "raf_alti",
        "hacim": round(float(v["hacim"]), 1) if v.get("hacim") else None,
        "olcum": "kamera" if v.get("olcum") == "kamera" else "elle",
    }
    key = _slug(f'{rec["marka"]} {rec["model"]} {rec["kasa"]} {rec["yillar"]}')
    with _LOCK:
        rows = load()
        for r in rows:
            if (_slug(f'{r["marka"]} {r["model"]} {r["kasa"]} {r["yillar"]}') == key
                    and all(abs(r[k] - rec[k]) <= 1.0 for k in ("uzunluk", "genislik_dar", "yukseklik"))):
                return r, False
        n = sum(1 for r in rows if r["id"].startswith(f"community-{key}"))
        rec["id"] = f"community-{key}" + (f"-{n + 1}" if n else "")
        rec["eklenme"] = time.strftime("%Y-%m-%d")
        rows.append(rec)
        _save(rows)
    return rec, True
