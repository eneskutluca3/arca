# Kurallı yoğun kıyas — süre sınırı 2 s (her yöntem)

Her hücre 4 bagaj × 5 örnek = 20 örnek; her örnekte TÜM KURALLARA uyan bir yerleşimin var olduğu biliniyor
(kurali_ornekler.py). Değer: tüm eşyaların yerleştiği örneklerin oranı (parantez içinde yerleşen hacim oranı).

| Doluluk | Eşya | eski | ems-sa | portföy-2 | portföy-4 |
|---|---|---|---|---|---|
| %80 | 8 | %95 (99.8) | %90 (99.5) | %95 (99.8) | %100 (100.0) |
| %80 | 12 | %80 (98.1) | %80 (98.6) | %90 (99.3) | %90 (99.3) |
| %80 | 16 | %20 (92.2) | %25 (94.1) | %30 (94.8) | %35 (96.3) |
| %90 | 8 | %90 (98.9) | %85 (98.2) | %90 (98.9) | %95 (99.6) |
| %90 | 12 | %25 (92.3) | %25 (93.0) | %40 (94.4) | %55 (96.6) |
| %90 | 16 | %0 (84.6) | %5 (88.5) | %5 (89.6) | %10 (91.7) |
| %100 | 8 | %100 (100.0) | %100 (100.0) | %100 (100.0) | %100 (100.0) |
| %100 | 12 | %10 (85.3) | %30 (90.7) | %40 (92.0) | %65 (95.4) |
| %100 | 16 | %0 (80.9) | %0 (81.5) | %0 (83.1) | %5 (86.0) |
| **Toplam** | | **%47** (92.5) | **%49** (93.8) | **%54** (94.7) | **%62** (96.1) |

Kural ihlali (bağımsız kalite denetimi): {'eski': 0, 'ems-sa': 0, 'portföy-2': 0, 'portföy-4': 0}
