"""H5 — Araç bagaj veritabanı.

Tek doğru kaynak: depo kökündeki  data/vehicles.csv  (elle, kaynaklı girilir).
Bu modül CSV'yi doğrular ve iOS uygulamasının okuduğu SQLite dosyasını üretir:

    cd server && python3 -m arca.vehicles build
    → ../Arca/Arca/vehicles.sqlite

Bagaj modeli (raporda sınırlılık olarak belirtilir):
    W = genislik_dar_cm   (tekerlek davlumbazları arası / tabandaki en dar genişlik)
    D = uzunluk_cm        (arka koltuk sırtlığından bagaj ağzına taban uzunluğu)
    H = yukseklik_cm      (tanımı yukseklik_tanimi sütununda: raf altı / bagaj ağzı / üretici "load height")
Davlumbaz konumu kaynaklarda verilmediği için en dar genişlik tüm tabana uygulanır
(güvenli taraf: plan gerçekte sığmayan bir yerleşim önermez). En geniş ölçü
(genislik_max_cm) yalnızca bilgi olarak saklanır.
"""
from __future__ import annotations

import csv
import sqlite3
import sys
from dataclasses import dataclass
from datetime import date
from pathlib import Path

from .models import Trunk

REPO = Path(__file__).resolve().parents[2]
CSV_PATH = REPO / "data" / "vehicles.csv"
SQLITE_PATH = REPO / "Arca" / "Arca" / "vehicles.sqlite"

KASA = {"hatchback", "sedan", "suv", "station", "mpv"}
YUKSEKLIK_TANIMI = {
    "raf_alti": "bagaj rafı / örtüsü altına kadar",
    "bagaj_agzi": "bagaj ağzı (açıklık) yüksekliği",
    "yukleme_yuksekligi": "üreticinin 'load height' değeri (taban → tavan)",
    "hacimden_tahmin": "üretici yükseklik vermemiş; H = 0.93 × V / (L·G) ile tahmin (kendi ölçümle doğrulanmalı)",
}

# Yükseklik tahmini için güvenlik katsayısı. Yüksekliği bilinen ve hacmi verilen 6 araçta
# V/(L·G) ÷ gerçek H oranı 0.51–1.07 çıktı (experiments/H5/yukseklik_tahmini.py). Tahmin çoğunlukla
# gerçekten düşük (güvenli taraf); en kötü durumu (1.07, Talisman) kapatmak için 1/1.07 ≈ 0.93 ile çarpılır.
TAHMIN_KATSAYI = 0.93


def tahmini_yukseklik(uzunluk_cm: float, genislik_cm: float, hacim_l: float) -> float:
    """VDA hacmi ve taban ölçülerinden güvenli tarafta kalan yükseklik tahmini (cm, 0.1 yuvarlı)."""
    return round(TAHMIN_KATSAYI * hacim_l * 1000.0 / (uzunluk_cm * genislik_cm), 1)
KAYNAK_TURU = {
    "uretici_kilavuz": "üretici kullanım kılavuzu",
    "uretici_teknik_sayfa": "üretici teknik ölçü sayfası",
    "uretici_brosur": "üretici broşürü",
    "uretici_basin": "üretici basın bülteni",
    "ikincil_resmi": "ikincil site (resmî veri olarak sunulan)",
    "kendi_olcum": "kendi ölçümümüz",
}
# Binek araç bagajı için makul aralıklar (cm) — veri girişi hatasını yakalamak için
ARALIK = {"uzunluk_cm": (40, 160), "genislik_dar_cm": (80, 140), "yukseklik_cm": (30, 100)}
MIN_KAYIT = 20  # H5 ölçütü


@dataclass(frozen=True)
class Vehicle:
    id: str
    marka: str
    model: str
    kasa: str
    yillar: str
    uzunluk_cm: float
    genislik_dar_cm: float
    genislik_max_cm: float | None
    yukseklik_cm: float
    yukseklik_tanimi: str
    hacim_l: float | None
    kaynak_turu: str
    kaynak_url: str
    erisim_tarihi: str
    not_: str

    @property
    def ad(self) -> str:
        return f"{self.marka} {self.model}"

    def trunk(self) -> Trunk:
        """Algoritmanın kullandığı bagaj (engel kutusu yok, en dar genişlik)."""
        return Trunk(name=self.ad, W=self.genislik_dar_cm, D=self.uzunluk_cm, H=self.yukseklik_cm)


def _opt_float(s: str) -> float | None:
    s = s.strip()
    return float(s) if s else None


def load_csv(path: Path = CSV_PATH) -> list[Vehicle]:
    with open(path, encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))
    return [Vehicle(
        id=r["id"].strip(), marka=r["marka"].strip(), model=r["model"].strip(), kasa=r["kasa"].strip(),
        yillar=r["yillar"].strip(),
        uzunluk_cm=float(r["uzunluk_cm"]), genislik_dar_cm=float(r["genislik_dar_cm"]),
        genislik_max_cm=_opt_float(r["genislik_max_cm"]), yukseklik_cm=float(r["yukseklik_cm"]),
        yukseklik_tanimi=r["yukseklik_tanimi"].strip(), hacim_l=_opt_float(r["hacim_l"]),
        kaynak_turu=r["kaynak_turu"].strip(), kaynak_url=r["kaynak_url"].strip(),
        erisim_tarihi=r["erisim_tarihi"].strip(), not_=r["not"].strip(),
    ) for r in rows]


def validate(vehicles: list[Vehicle]) -> list[str]:
    """Veri hatalarını döndürür (boş liste = sorun yok)."""
    errors: list[str] = []
    seen: set[str] = set()
    for v in vehicles:
        p = f"[{v.id}]"
        if not v.id or v.id in seen:
            errors.append(f"{p} kimlik boş ya da tekrar ediyor")
        seen.add(v.id)
        if v.kasa not in KASA:
            errors.append(f"{p} bilinmeyen kasa tipi: {v.kasa}")
        if v.yukseklik_tanimi not in YUKSEKLIK_TANIMI:
            errors.append(f"{p} bilinmeyen yükseklik tanımı: {v.yukseklik_tanimi}")
        if v.kaynak_turu not in KAYNAK_TURU:
            errors.append(f"{p} bilinmeyen kaynak türü: {v.kaynak_turu}")
        if v.kaynak_turu != "kendi_olcum" and not v.kaynak_url.startswith("https://"):
            errors.append(f"{p} kaynak bağlantısı yok ya da https değil")
        for alan, (lo, hi) in ARALIK.items():
            val = getattr(v, alan)
            if not lo <= val <= hi:
                errors.append(f"{p} {alan}={val} makul aralığın ({lo}-{hi}) dışında")
        if v.yukseklik_tanimi == "hacimden_tahmin":
            if v.hacim_l is None:
                errors.append(f"{p} hacimden tahmin için hacim gerekli")
            elif abs(v.yukseklik_cm - tahmini_yukseklik(v.uzunluk_cm, v.genislik_dar_cm, v.hacim_l)) > 0.05:
                errors.append(f"{p} tahmini yükseklik formülle uyuşmuyor "
                              f"(beklenen {tahmini_yukseklik(v.uzunluk_cm, v.genislik_dar_cm, v.hacim_l)})")
        if v.genislik_max_cm is not None and v.genislik_max_cm < v.genislik_dar_cm:
            errors.append(f"{p} en geniş ölçü en dar ölçüden küçük")
        if v.hacim_l is not None and not 100 <= v.hacim_l <= 1000:
            errors.append(f"{p} hacim {v.hacim_l} L makul değil")
        try:
            date.fromisoformat(v.erisim_tarihi)
        except ValueError:
            errors.append(f"{p} erişim tarihi YYYY-AA-GG değil")
    if len(vehicles) < MIN_KAYIT:
        errors.append(f"kayıt sayısı {len(vehicles)} < {MIN_KAYIT} (H5)")
    return errors


SCHEMA = """
CREATE TABLE vehicles (
    id TEXT PRIMARY KEY,
    marka TEXT NOT NULL,
    model TEXT NOT NULL,
    kasa TEXT NOT NULL,
    yillar TEXT NOT NULL,
    uzunluk_cm REAL NOT NULL,
    genislik_dar_cm REAL NOT NULL,
    genislik_max_cm REAL,
    yukseklik_cm REAL NOT NULL,
    yukseklik_tanimi TEXT NOT NULL,
    hacim_l REAL,
    kaynak_turu TEXT NOT NULL,
    kaynak_url TEXT NOT NULL,
    erisim_tarihi TEXT NOT NULL,
    notlar TEXT NOT NULL
);
CREATE TABLE meta (anahtar TEXT PRIMARY KEY, deger TEXT NOT NULL);
"""


def build_sqlite(vehicles: list[Vehicle], path: Path = SQLITE_PATH) -> None:
    errors = validate(vehicles)
    if errors:
        raise ValueError("Veri doğrulanamadı:\n" + "\n".join(errors))
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.exists():
        path.unlink()
    con = sqlite3.connect(path)
    try:
        con.executescript(SCHEMA)
        con.executemany(
            "INSERT INTO vehicles VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
            [(v.id, v.marka, v.model, v.kasa, v.yillar, v.uzunluk_cm, v.genislik_dar_cm, v.genislik_max_cm,
              v.yukseklik_cm, v.yukseklik_tanimi, v.hacim_l, v.kaynak_turu, v.kaynak_url, v.erisim_tarihi, v.not_)
             for v in sorted(vehicles, key=lambda v: (v.marka, v.model))])
        con.executemany("INSERT INTO meta VALUES (?,?)", [
            ("surum", "1"), ("kayit_sayisi", str(len(vehicles))),
            ("kaynak", "data/vehicles.csv"),
        ])
        con.commit()
    finally:
        con.close()


def read_sqlite(path: Path = SQLITE_PATH) -> list[Vehicle]:
    con = sqlite3.connect(path)
    try:
        rows = con.execute("SELECT * FROM vehicles ORDER BY marka, model").fetchall()
    finally:
        con.close()
    return [Vehicle(*r) for r in rows]


def main(argv: list[str]) -> int:
    cmd = argv[1] if len(argv) > 1 else "check"
    vehicles = load_csv()
    errors = validate(vehicles)
    for e in errors:
        print("HATA:", e)
    if errors:
        return 1
    if cmd == "build":
        build_sqlite(vehicles)
        print(f"{len(vehicles)} araç → {SQLITE_PATH}")
    else:
        print(f"{len(vehicles)} araç, hata yok")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
