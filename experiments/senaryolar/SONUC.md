# Gerçekçi senaryolar — algoritma vs. kesin çözücü

Algoritma: uygulamanın paralel portföyü (EMS/uç nokta + tavlama, kurallı CP-SAT, dalışlar), 2 s, tüm kurallar açık.
CP-SAT: yalnızca geometri (kurallar yok) → sığabilecek eşya sayısı için üst sınır.

| Senaryo | Araç (bagaj, cm) | Doluluk | Yerleşen | CP-SAT üst sınır | Kural ihlali | Yatıklık | Ağır alçakta | Süre |
|---|---|---|---|---|---|---|---|---|
| Hafta sonu kaçamağı | Renault Clio IV (101×65×56) | 0.34 | 4/4 | 4/4 | 0 | 1.00 | 0.71 | 507 ms |
| Haftalık market | Renault Clio IV (101×65×56) | 0.46 | 7/7 | 7/7 | 0 | 0.91 | 0.72 | 502 ms |
| Aile tatili (4 kişi) | Volvo XC60 (2. nesil) (112×96×78) | 0.49 | 7/7 | 7/7 | 0 | 1.00 | 0.65 | 502 ms |
| Tatil, kompakt SUV | Dacia Duster (3. nesil) (100×66×71) | 0.64 | 5/5 | 5/5 | 0 | 0.55 | 0.55 | 573 ms |
| Bebekli gezi | Volvo V60 (2. nesil) (106×103×64) | 0.50 | 5/5 | 5/5 | 0 | 1.00 | 0.71 | 502 ms |
| İş seyahati, sedan | Renault Talisman (114×120×42) | 0.46 | 5/5 | 5/5 | 0 | 1.00 | 0.71 | 502 ms |
| Taşınma kolileri | Dacia Sandero (3. nesil makyajlı) (103×82×60) | 0.43 | 6/6 | 6/6 | 0 | 1.00 | 0.75 | 503 ms |
| Kırılganlar ve market | Dacia Duster (3. nesil) (100×66×71) | 0.40 | 6/6 | 6/6 | 0 | 1.00 | 0.70 | 502 ms |
| Elektrikli fastback | Polestar Polestar 2 (100×102×45) | 0.42 | 4/4 | 4/4 | 0 | 1.00 | 0.75 | 501 ms |
| Küçük hatchback, çok eşya | Renault Clio IV (101×65×56) | 0.74 | 5/5 | 5/5 | 0 | 0.56 | 0.55 | 549 ms |

Sığmayanlar ve öneriler:

