# H3 sonuçları (son sürüm, 14.12.2026) — uygulamanın algoritması vs CP-SAT

Tohum = 2026; n = [4, 5, 6, 7, 8], her n için 6 örnek; CP-SAT 60 s (yalnız geometri);
sezgisel = paralel portföy, 2 s. U = yerleşen hacim / kullanılabilir hacim (%). Fark = U_exact − U_sezgisel.

| Set | n | Ort. doluluk | Kanıtlanmış optimum | U_exact | U_portföy (geo) | U_portföy (kurallı) | Fark geo | Fark kurallı |
|---|---|---|---|---|---|---|---|---|
| kolay | 4 | 0.36 | 6/6 | 36.4 | 36.4 | 36.4 | 0.00 | 0.00 |
| kolay | 5 | 0.40 | 6/6 | 39.8 | 39.8 | 39.8 | 0.00 | 0.00 |
| kolay | 6 | 0.48 | 6/6 | 47.0 | 47.0 | 44.8 | 0.00 | 2.12 |
| kolay | 7 | 0.57 | 6/6 | 57.0 | 57.0 | 55.7 | 0.00 | 1.24 |
| kolay | 8 | 0.54 | 6/6 | 53.6 | 53.6 | 53.0 | 0.00 | 0.59 |
| sikisik | 4 | 0.76 | 6/6 | 55.5 | 55.5 | 47.7 | 0.00 | 7.78 |
| sikisik | 5 | 0.83 | 6/6 | 51.7 | 51.7 | 48.7 | 0.00 | 2.97 |
| sikisik | 6 | 1.01 | 6/6 | 63.2 | 63.2 | 54.6 | 0.00 | 8.57 |
| sikisik | 7 | 1.19 | 6/6 | 65.7 | 65.7 | 57.3 | 0.00 | 8.37 |
| sikisik | 8 | 1.12 | 6/6 | 64.7 | 64.7 | 54.6 | 0.00 | 10.11 |

**kolay:** ortalama fark geo 0.00 puan (en büyük 0.00), kurallı 0.79 puan (en büyük 7.47); optimumu bulunan örnek (geo, fark ≤ 0,01): 30/30

**sikisik:** ortalama fark geo 0.00 puan (en büyük 0.00), kurallı 7.56 puan (en büyük 18.24); optimumu bulunan örnek (geo, fark ≤ 0,01): 30/30

**H3 (ortalama fark < 10 puan):** geo 0.00 puan → SAĞLANDI; kurallı (üst sınıra göre) 4.18 puan → SAĞLANDI
