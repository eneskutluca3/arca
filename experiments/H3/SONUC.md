# H3 sonuçları — sezgisel vs CP-SAT kesin çözüm

Tohum = 2026; her set için n = [4, 5, 6, 7, 8], her n için 6 örnek; CP-SAT süre sınırı = 60 s; yerel arama (YA) = 1 s.

- U = yerleştirilen hacim / kullanılabilir bagaj hacmi (%). Fark = U_exact − U_sezgisel (yüzde puan).
- Doluluk oranı = toplam eşya hacmi / bagaj hacmi (>1 ise eşyaların hepsi sığamaz).
- Kesin model destek, kırılgan, ağırlık ve yükleme sırası kurallarını içermez → kısıtlı problem için **üst sınırdır**.
- 'geo' = sezgisel de yalnızca geometri kurallarıyla çalıştı (birebir karşılaştırma).

## Set: kolay — Deney bagajı 100×90×50

| n | ort. doluluk | CP-SAT optimum | U_exact | U_EP (geo) | U_EP+YA (geo) | U_EP+YA (kısıtlı) | Fark geo | Fark kısıtlı | ort. CP-SAT süresi (s) |
|---|---|---|---|---|---|---|---|---|---|
| 4 | 0.36 | 6/6 | 36.4 | 30.4 | 35.3 | 35.3 | 1.04 | 1.04 | 0.01 |
| 5 | 0.40 | 6/6 | 39.8 | 31.9 | 39.8 | 39.4 | 0.00 | 0.41 | 0.01 |
| 6 | 0.48 | 6/6 | 47.0 | 37.3 | 46.2 | 45.2 | 0.78 | 1.76 | 0.01 |
| 7 | 0.57 | 6/6 | 57.0 | 48.0 | 55.8 | 52.1 | 1.11 | 4.87 | 0.02 |
| 8 | 0.54 | 6/6 | 53.6 | 42.5 | 53.0 | 50.9 | 0.59 | 2.63 | 0.02 |

**Ortalama fark (geo):** 0.70 puan (en büyük 6.69).
**Ortalama fark (kısıtlı):** 2.14 puan (en büyük 15.84).
**En küçük fark (geo):** 0.00 (negatif olmamalı: kesin çözüm sezgiselden kötü olamaz).

## Set: sikisik — Küçük bagaj 80×60×45

| n | ort. doluluk | CP-SAT optimum | U_exact | U_EP (geo) | U_EP+YA (geo) | U_EP+YA (kısıtlı) | Fark geo | Fark kısıtlı | ort. CP-SAT süresi (s) |
|---|---|---|---|---|---|---|---|---|---|
| 4 | 0.76 | 6/6 | 55.5 | 33.1 | 48.9 | 42.6 | 6.60 | 12.91 | 0.01 |
| 5 | 0.83 | 6/6 | 51.7 | 42.3 | 47.3 | 47.3 | 4.34 | 4.34 | 0.01 |
| 6 | 1.01 | 6/6 | 64.9 | 41.1 | 58.8 | 54.1 | 6.04 | 10.78 | 0.01 |
| 7 | 1.19 | 6/6 | 67.3 | 41.2 | 61.1 | 54.0 | 6.21 | 13.29 | 0.03 |
| 8 | 1.12 | 6/6 | 66.6 | 45.5 | 57.6 | 55.0 | 8.91 | 11.58 | 0.03 |

**Ortalama fark (geo):** 6.42 puan (en büyük 18.47).
**Ortalama fark (kısıtlı):** 10.58 puan (en büyük 26.94).
**En küçük fark (geo):** 0.00 (negatif olmamalı: kesin çözüm sezgiselden kötü olamaz).

## H3 değerlendirmesi (ölçüt: ortalama fark < 10 puan)

- Tüm örnekler, geo: 3.56 puan → SAĞLANDI
- Tüm örnekler, kısıtlı (üst sınıra göre): 6.36 puan → SAĞLANDI

## Doğrulama ve ek gözlemler (13.11.2026)

- CP-SAT'ın 30 sıkışık örnekteki çözümleri ayrıca kontrol edildi: sınır, çakışmama, engel ve izinli yön
  kurallarının hepsi sağlanıyor; bulunan değer kanıtlanmış üst sınıra eşit (gerçek optimum).
- CP-SAT bu boyutta (n ≤ 8) çok hızlıdır (≤ 0,03 s). Kolay sette eşyaların hepsi sığdığı için optimum
  doğrudan "hepsini yerleştir" olur; bu yüzden asıl ayırt edici sonuçlar sıkışık settedir.
- Yerel arama süresini 1 s'den 2,5 s'ye çıkarmak sıkışık örneklerde farkı değiştirmedi
  (geo 6,32 → 6,32; kısıtlı 11,88 → 11,88). Arama yerel optimuma takılıyor; iyileştirme için
  yeniden başlatma / benzetimli tavlama / farklı puan fonksiyonları denenebilir.
- Kısıtlı sezgiselin farkı, gerçek kısıtlı optimuma değil GEVŞEK üst sınıra göredir; gerçek fark daha küçüktür.
