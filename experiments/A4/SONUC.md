# A4 referanslı ölçüm — hata benzetimi (Monte Carlo)

Tohum = 2026; her hücre 400 deneme × 2 kenar; kamera 4032×3024 px, yatay görüş açısı 69.0°;
kâğıt yüzün ortasında, yüz görüntünün ~%70'ini kaplıyor; köşe işaretleme hatası N(0, σ) piksel.

Ortalama mutlak hata (cm) — satır: yüz ve açı, sütun: σ

| Yüz (cm) | Açı | σ = 2 px | σ = 5 px | σ = 10 px |
|---|---|---|---|---|
| 30×20 | 0° | 0.03 | 0.06 | 0.13 |
| 30×20 | 20° | 0.03 | 0.07 | 0.13 |
| 30×20 | 40° | 0.03 | 0.08 | 0.15 |
| 30×20 | 60° | 0.04 | 0.11 | 0.23 |
| 30×20 | 70° | 0.06 | 0.16 | 0.31 |
| 50×40 | 0° | 0.06 | 0.14 | 0.31 |
| 50×40 | 20° | 0.06 | 0.16 | 0.31 |
| 50×40 | 40° | 0.07 | 0.18 | 0.38 |
| 50×40 | 60° | 0.10 | 0.25 | 0.52 |
| 50×40 | 70° | 0.14 | 0.35 | 0.72 |
| 80×50 | 0° | 0.14 | 0.34 | 0.71 |
| 80×50 | 20° | 0.13 | 0.35 | 0.72 |
| 80×50 | 40° | 0.15 | 0.40 | 0.79 |
| 80×50 | 60° | 0.19 | 0.52 | 1.15 |
| 80×50 | 70° | 0.24 | 0.69 | 1.87 |

σ = 5 px'te en kötü ortalama hata: 0.69 cm (±3 cm sınırının altında).

Yorum için bkz. ana rapor; ham veriler a4_sonuclar.csv.
