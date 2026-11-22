"""H5 — Hacimden yükseklik tahmininin doğrulanması.

Yüksekliği üreticiden bilinen VE hacmi verilen araçlarda  V / (L·G)  ile gerçek H karşılaştırılır.
Oran < 1 → tahmin gerçekten düşük (güvenli taraf: plan bagaja sığmayan bir şey önermez).
Güvenlik katsayısı = 1 / en büyük oran.   Çalıştırma:  python3 experiments/H5/yukseklik_tahmini.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "server"))
from arca.vehicles import TAHMIN_KATSAYI, load_csv

bilinen = [v for v in load_csv() if v.hacim_l and v.yukseklik_tanimi != "hacimden_tahmin"]
print("| Araç | Gerçek H (cm) | V/(L·G) (cm) | Oran | 0.93 ile tahmin | Güvenli mi |")
print("|---|---|---|---|---|---|")
oranlar = []
for v in bilinen:
    ham = v.hacim_l * 1000 / (v.uzunluk_cm * v.genislik_dar_cm)
    oran = ham / v.yukseklik_cm
    oranlar.append(oran)
    t = TAHMIN_KATSAYI * ham
    print(f"| {v.ad} | {v.yukseklik_cm:.1f} | {ham:.1f} | {oran:.2f} | {t:.1f} | {'evet' if t <= v.yukseklik_cm else 'HAYIR'} |")
print(f"\n{len(oranlar)} araç; oran {min(oranlar):.2f}–{max(oranlar):.2f}; önerilen katsayı 1/{max(oranlar):.2f} = {1/max(oranlar):.3f}"
      f" (kullanılan {TAHMIN_KATSAYI})")
