# H2 sonuçları (son sürüm, 14.12.2026) — plan üretme süresi, uçtan uca servis işlevi

Tohum = 2027; her set ve n için 10 örnek. Ölçülen: api.pack() (paralel portföy, süre sınırı 2 s,
+ sığmayanlar için öneriler), ağ hariç. Ortam: 4 çekirdekli Linux, 3 işçi süreç.

| Set | n | Ortalama süre (s) | En kötü süre (s) | Ort. öneri süresi (ms) | Ort. yerleşen | Ort. hacim kullanımı (%) |
|---|---|---|---|---|---|---|
| kolay | 5 | 0.51 | 0.55 | 0 | 5.0/5 | 40.0 |
| kolay | 10 | 1.97 | 2.62 | 243 | 9.5/10 | 63.9 |
| kolay | 15 | 2.61 | 2.62 | 605 | 11.1/15 | 75.7 |
| sikisik | 5 | 1.91 | 2.15 | 50 | 3.2/5 | 53.5 |
| sikisik | 10 | 2.54 | 2.62 | 543 | 5.0/10 | 65.7 |
| sikisik | 15 | 2.60 | 2.61 | 603 | 5.8/15 | 72.7 |

**En kötü süre:** 2.62 s → H2 (< 3 s): SAĞLANDI
