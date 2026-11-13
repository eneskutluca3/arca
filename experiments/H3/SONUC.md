# H3 sonuçları — sezgisel vs CP-SAT kesin çözüm

Tohum = 2026; her set için n = [4, 5, 6, 7, 8], her n için 6 örnek; CP-SAT süre sınırı = 60 s; yerel arama (YA) = 1 s.

- U = yerleştirilen hacim / kullanılabilir bagaj hacmi (%). Fark = U_exact − U_sezgisel (yüzde puan).
- Doluluk oranı = toplam eşya hacmi / bagaj hacmi (>1 ise eşyaların hepsi sığamaz).
- Kesin model destek, kırılgan, ağırlık ve yükleme sırası kurallarını içermez → kısıtlı problem için **üst sınırdır**.
- 'geo' = sezgisel de yalnızca geometri kurallarıyla çalıştı (birebir karşılaştırma).

## Set: kolay — Deney bagajı 100×90×50

| n | ort. doluluk | CP-SAT optimum | U_exact | U_EP (geo) | U_EP+YA (geo) | U_EP+YA (kısıtlı) | Fark geo | Fark kısıtlı | ort. CP-SAT süresi (s) |
|---|---|---|---|---|---|---|---|---|---|
| 4 | 0.36 | 6/6 | 36.4 | 30.4 | 36.4 | 36.4 | 0.00 | 0.00 | 0.01 |
| 5 | 0.40 | 6/6 | 39.8 | 31.9 | 39.8 | 39.8 | 0.00 | 0.00 | 0.01 |
| 6 | 0.48 | 6/6 | 47.0 | 37.3 | 47.0 | 46.0 | 0.00 | 0.95 | 0.01 |
| 7 | 0.57 | 6/6 | 57.0 | 48.0 | 57.0 | 55.4 | 0.00 | 1.59 | 0.02 |
| 8 | 0.54 | 6/6 | 53.6 | 42.5 | 53.6 | 53.0 | 0.00 | 0.59 | 0.02 |

**Ortalama fark (geo):** 0.00 puan (en büyük 0.00).
**Ortalama fark (kısıtlı):** 0.63 puan (en büyük 9.57).
**En küçük fark (geo):** 0.00 (negatif olmamalı: kesin çözüm sezgiselden kötü olamaz).

## Set: sikisik — Küçük bagaj 80×60×45

| n | ort. doluluk | CP-SAT optimum | U_exact | U_EP (geo) | U_EP+YA (geo) | U_EP+YA (kısıtlı) | Fark geo | Fark kısıtlı | ort. CP-SAT süresi (s) |
|---|---|---|---|---|---|---|---|---|---|
| 4 | 0.76 | 6/6 | 55.5 | 33.1 | 52.9 | 47.7 | 2.61 | 7.78 | 0.01 |
| 5 | 0.83 | 6/6 | 51.7 | 42.3 | 50.3 | 48.7 | 1.42 | 2.97 | 0.01 |
| 6 | 1.01 | 6/6 | 64.9 | 41.1 | 61.9 | 56.5 | 2.99 | 8.36 | 0.01 |
| 7 | 1.19 | 6/6 | 67.3 | 41.2 | 64.2 | 58.2 | 3.09 | 9.10 | 0.02 |
| 8 | 1.12 | 6/6 | 66.6 | 45.5 | 63.4 | 56.6 | 3.19 | 9.91 | 0.03 |

**Ortalama fark (geo):** 2.66 puan (en büyük 11.79).
**Ortalama fark (kısıtlı):** 7.62 puan (en büyük 20.94).
**En küçük fark (geo):** 0.00 (negatif olmamalı: kesin çözüm sezgiselden kötü olamaz).

## H3 değerlendirmesi (ölçüt: ortalama fark < 10 puan)

- Tüm örnekler, geo: 1.33 puan → SAĞLANDI
- Tüm örnekler, kısıtlı (üst sınıra göre): 4.13 puan → SAĞLANDI
