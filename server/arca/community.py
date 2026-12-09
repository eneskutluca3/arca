"""Topluluk araç listesi (3.12).

Kullanıcı kendi aracını önce yalnız telefonuna kaydeder; isterse "Herkesle paylaş" der ve araç bu
listeye eklenir. Servise bağlanan tüm uygulamalar listeyi görür (araç seçme ekranında "Topluluk araçları").
Kayıtlar data/community_vehicles.json dosyasında tutulur (ARCA_COMMUNITY_PATH ile değiştirilebilir).
Doğrulama (3.12): (1) paylaşırken otomatik kontrol — kasa tipine göre makul ölçü aralığı, ölçünün dayanağı
(kamera ya da üretici hacmi), hacim/ölçü ve veritabanıyla tutarlılık (uyarı); (2) topluluk onayı — kayıt
"doğrulanmadı" başlar, aynı araca sahip başka bir kullanıcı onaylayınca "doğrulandı" olur; yeterince "ölçü
yanlış" bildirimi alan kayıt listeden gizlenir. Gömülü veritabanına almak yine bakımcının işidir.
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


# Kasa tipine göre makul bagaj ölçüleri (cm): (en dar genişlik, taban derinliği, yükseklik). Geniş tutuldu;
# dışında kalan ölçü büyük olasılıkla yanlış girilmiştir (cm yerine mm, genişlik yerine aracın genişliği vb.).
BODY_RANGES = {
    "hatchback": ((75, 120), (40, 95), (35, 80)),
    "sedan": ((75, 125), (65, 125), (28, 65)),
    "suv": ((80, 130), (55, 125), (40, 95)),
    "station": ((80, 130), (75, 135), (40, 100)),
    "mpv": ((80, 140), (30, 150), (40, 125)),
}
KASA_ADI = {"hatchback": "Hatchback", "sedan": "Sedan", "suv": "SUV", "station": "Station wagon", "mpv": "MPV"}
DIM_ADI = {"genislik_dar": "genişlik", "uzunluk": "derinlik", "yukseklik": "yükseklik"}
DIMS = ("genislik_dar", "uzunluk", "yukseklik")
CONFIRM_TOL_CM = 3.0     # başka bir kullanıcının ölçüsü bu kadar yakınsa "aynı ölçü" sayılır
CONFIRMS_NEEDED = 1      # bu kadar bağımsız onayla "doğrulandı"
REPORTS_TO_HIDE = 3      # bu kadar "ölçü yanlış" bildirimi (onaydan fazlaysa) → listeden gizlenir


def validate(v: dict) -> str | None:
    """Paylaşımı engelleyen hata yoksa None, varsa kullanıcıya gösterilecek kısa açıklama."""
    if not str(v.get("marka", "")).strip() or not str(v.get("model", "")).strip():
        return "marka ve model gerekli"
    if v.get("kasa") not in KASALAR:
        return "kasa tipi geçersiz"
    for k, (lo, hi) in LIMITS.items():
        x = v.get(k)
        if not isinstance(x, (int, float)) or not lo <= x <= hi:
            return f"{k} {lo}-{hi} cm arasında olmalı"
    for k, (lo, hi) in zip(DIMS, BODY_RANGES[v["kasa"]]):
        if not lo <= v[k] <= hi:
            return (f"{KASA_ADI[v['kasa']]} bagajı için {DIM_ADI[k]} {lo}-{hi} cm arasında olmalı "
                    f"(girilen {v[k]:g} cm). Ölçüyü kontrol edin.")
    mx = v.get("genislik_max")
    if mx is not None and not (v["genislik_dar"] <= mx <= v["genislik_dar"] + 60):
        return "En geniş yer, en dar yerden küçük ya da 60 cm'den fazla büyük olamaz."
    # Herkese açık veri için ölçünün bir dayanağı olmalı: kamerayla ölçüm ya da üreticinin bagaj hacmi
    if v.get("olcum") != "kamera" and not v.get("hacim"):
        return ("Herkesle paylaşmak için bagajı kamerayla ölçün ya da üreticinin verdiği bagaj hacmini (litre) "
                "girin. Aracınız yine de telefonunuzda kayıtlı kalır.")
    return None


def _catalog() -> list[dict]:
    import csv
    p = Path(__file__).resolve().parents[2] / "data" / "vehicles.csv"
    try:
        with open(p, encoding="utf-8") as f:
            return list(csv.DictReader(f))
    except OSError:
        return []


def _same_model(a_marka: str, a_model: str, b_marka: str, b_model: str) -> bool:
    if _slug(a_marka) != _slug(b_marka):
        return False
    x, y = _slug(a_model), _slug(b_model)
    return bool(x) and bool(y) and (x in y or y in x)


def warnings(v: dict) -> list[str]:
    """Paylaşımı engellemeyen ama kullanıcıya sorulacak tutarsızlıklar."""
    out: list[str] = []
    box_l = v["genislik_dar"] * v["uzunluk"] * v["yukseklik"] / 1000
    if v.get("hacim"):
        ratio = v["hacim"] / box_l
        if not 0.6 <= ratio <= 2.2:
            out.append(f"Girilen hacim ({v['hacim']:.0f} L) ölçülerle uyuşmuyor: ölçülerden çıkan kutu yaklaşık "
                       f"{box_l:.0f} L.")
    for r in _catalog():
        if r.get("kasa") == v["kasa"] and _same_model(v["marka"], v["model"], r.get("marka", ""), r.get("model", "")):
            ref = {"genislik_dar": r.get("genislik_dar_cm"), "uzunluk": r.get("uzunluk_cm"), "yukseklik": r.get("yukseklik_cm")}
            try:
                ref = {k: float(x) for k, x in ref.items()}
            except (TypeError, ValueError):
                continue
            if any(abs(v[k] - ref[k]) > 0.15 * ref[k] for k in DIMS):
                out.append(f"Veritabanındaki {r['marka']} {r['model']}: {ref['genislik_dar']:g} × {ref['uzunluk']:g} × "
                           f"{ref['yukseklik']:g} cm. Sizin ölçüleriniz bundan çok farklı.")
            break
    return out


def _public(r: dict) -> dict:
    """Listede gösterilecek alanlar (cihaz kimlikleri dışarı verilmez)."""
    out = {k: x for k, x in r.items() if k not in ("olusturan", "onaylar", "sikayetler", "gizli")}
    out["durum"] = r.get("durum", "dogrulanmadi")
    out["onay"] = len(r.get("onaylar", []))
    return out


def load_public() -> list[dict]:
    return [_public(r) for r in load() if not r.get("gizli")]


def _confirm(r: dict, cihaz: str) -> bool:
    """Bağımsız onay ekler (kendi aracını onaylayamaz). Eklendiyse True."""
    if not cihaz or cihaz == r.get("olusturan") or cihaz in r.setdefault("onaylar", []):
        return False
    r["onaylar"].append(cihaz)
    if len(r["onaylar"]) >= CONFIRMS_NEEDED:
        r["durum"] = "dogrulandi"
    return True


def add(v: dict, cihaz: str = "", uyarilar: list[str] | None = None) -> tuple[dict, bool]:
    """Aracı ekler. Aynı araç (marka, model, kasa, yıl) yakın ölçülerle zaten varsa onu döndürür; başka bir
    cihazdan geliyorsa bu bir ONAY sayılır (iki kişi aynı aracı aynı ölçülerle girdi).
    Dönüş: (kayıt, yeni_mi)."""
    rec = {
        "marka": str(v["marka"]).strip(), "model": str(v["model"]).strip(), "kasa": v["kasa"],
        "yillar": str(v.get("yillar") or "").strip(),
        "uzunluk": round(float(v["uzunluk"]), 1), "genislik_dar": round(float(v["genislik_dar"]), 1),
        "yukseklik": round(float(v["yukseklik"]), 1),
        "genislik_max": round(float(v["genislik_max"]), 1) if v.get("genislik_max") else None,
        "yukseklik_tanimi": v.get("yukseklik_tanimi") if v.get("yukseklik_tanimi") in ("raf_alti", "bagaj_agzi") else "raf_alti",
        "hacim": round(float(v["hacim"]), 1) if v.get("hacim") else None,
        "olcum": "kamera" if v.get("olcum") == "kamera" else "elle",
        "durum": "dogrulanmadi", "olusturan": cihaz, "onaylar": [], "sikayetler": [],
        "uyarilar": list(uyarilar or []),
    }
    key = _slug(f'{rec["marka"]} {rec["model"]} {rec["kasa"]} {rec["yillar"]}')
    with _LOCK:
        rows = load()
        for r in rows:
            if (_slug(f'{r["marka"]} {r["model"]} {r["kasa"]} {r["yillar"]}') == key
                    and all(abs(r[k] - rec[k]) <= CONFIRM_TOL_CM for k in DIMS)):
                if _confirm(r, cihaz):
                    _save(rows)
                return _public(r), False
        n = sum(1 for r in rows if r["id"].startswith(f"community-{key}"))
        rec["id"] = f"community-{key}" + (f"-{n + 1}" if n else "")
        rec["eklenme"] = time.strftime("%Y-%m-%d")
        rows.append(rec)
        _save(rows)
    return _public(rec), True


class CommunityError(Exception):
    def __init__(self, status: int, message: str):
        super().__init__(message)
        self.status = status
        self.message = message


def confirm(vid: str, cihaz: str, olculer: dict | None = None) -> dict:
    """"Benim aracım da bu" onayı. Ölçü verildiyse kayıtla CONFIRM_TOL_CM içinde tutmalı."""
    if not cihaz:
        raise CommunityError(422, "cihaz kimliği gerekli")
    with _LOCK:
        rows = load()
        r = next((x for x in rows if x.get("id") == vid and not x.get("gizli")), None)
        if r is None:
            raise CommunityError(404, "araç bulunamadı")
        if cihaz == r.get("olusturan"):
            raise CommunityError(409, "Kendi paylaştığınız aracı onaylayamazsınız.")
        if olculer:
            off = [DIM_ADI[k] for k in DIMS if olculer.get(k) is not None and abs(olculer[k] - r[k]) > CONFIRM_TOL_CM]
            if off:
                raise CommunityError(422, f"Ölçüleriniz bu kayıtla tutmuyor ({', '.join(off)} {CONFIRM_TOL_CM:g} cm'den "
                                          f"fazla farklı). Ölçünüzü ayrı bir araç olarak paylaşabilirsiniz.")
        if _confirm(r, cihaz):
            if cihaz in r.get("sikayetler", []):
                r["sikayetler"].remove(cihaz)
            _save(rows)
        return _public(r)


def report(vid: str, cihaz: str) -> dict:
    """"Bu ölçüler yanlış" bildirimi. Yeterince bildirim (ve onaydan fazla) → araç listeden gizlenir."""
    if not cihaz:
        raise CommunityError(422, "cihaz kimliği gerekli")
    with _LOCK:
        rows = load()
        r = next((x for x in rows if x.get("id") == vid and not x.get("gizli")), None)
        if r is None:
            raise CommunityError(404, "araç bulunamadı")
        sik = r.setdefault("sikayetler", [])
        if cihaz not in sik and cihaz != r.get("olusturan"):
            sik.append(cihaz)
            if cihaz in r.get("onaylar", []):
                r["onaylar"].remove(cihaz)
            if len(sik) >= REPORTS_TO_HIDE and len(sik) > len(r.get("onaylar", [])):
                r["gizli"] = True
            _save(rows)
        out = _public(r)
        out["gizli"] = bool(r.get("gizli"))
        return out
