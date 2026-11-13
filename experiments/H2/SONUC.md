# H2 sonuçları — plan üretme süresi

Tohum = 2027; her set ve n için 20 örnek; tavlama süre bütçesi = 1 s; tüm kısıtlar açık.
Ölçüm ortamı: geliştirme bilgisayarı (Python 3, tek iş parçacığı).

| Set | n | EP süresi ort. (ms) | EP süresi en kötü (ms) | Toplam süre ort. (s) | Toplam süre en kötü (s) | U EP (%) | U EP+tavlama (%) |
|---|---|---|---|---|---|---|---|
| kolay | 5 | 0.4 | 0.6 | 0.06 | 1.00 | 32.1 | 37.4 |
| kolay | 10 | 1.3 | 2.0 | 0.82 | 1.00 | 41.9 | 61.7 |
| kolay | 15 | 2.6 | 3.8 | 1.00 | 1.00 | 45.6 | 64.1 |
| sikisik | 5 | 0.4 | 0.5 | 0.86 | 1.00 | 39.3 | 54.7 |
| sikisik | 10 | 1.0 | 1.3 | 1.00 | 1.00 | 45.2 | 63.4 |
| sikisik | 15 | 1.7 | 2.5 | 1.00 | 1.00 | 47.2 | 63.4 |

**En kötü toplam süre:** 1.00 s → H2 (< 3 s): SAĞLANDI

Not: Telefon–servis ağ gecikmesi uçtan uca testte (2. hafta) ayrıca ölçülecek.
