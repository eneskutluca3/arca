# Gerçekçi senaryolar — algoritma vs. kesin çözücü

Algoritma: uç nokta + benzetimli tavlama, 1 s, tüm kurallar açık (1–7).
CP-SAT: yalnızca geometri (kurallar yok) → sığabilecek eşya sayısı için üst sınır.

| Senaryo | Araç (bagaj, cm) | Doluluk | Yerleşen | CP-SAT üst sınır | Kural ihlali | Yatıklık | Ağır alçakta | Süre |
|---|---|---|---|---|---|---|---|---|
| Hafta sonu kaçamağı | Renault Clio IV (101×65×56) | 0.34 | 4/4 | 4/4 | 0 | 1.00 | 0.71 | 1000 ms |
| Haftalık market | Renault Clio IV (101×65×56) | 0.46 | 7/7 | 7/7 | 0 | 0.91 | 0.72 | 1000 ms |
| Aile tatili (4 kişi) | Volvo XC60 (2. nesil) (112×96×78) | 0.49 | 7/7 | 7/7 | 0 | 1.00 | 0.65 | 1000 ms |
| Tatil, kompakt SUV | Dacia Duster (3. nesil) (100×66×71) | 0.64 | 5/5 | 5/5 | 0 | 0.55 | 0.55 | 1000 ms |
| Bebekli gezi | Volvo V60 (2. nesil) (106×103×64) | 0.50 | 5/5 | 5/5 | 0 | 1.00 | 0.71 | 1000 ms |
| İş seyahati, sedan | Renault Talisman (114×120×42) | 0.46 | 5/5 | 5/5 | 0 | 1.00 | 0.71 | 1000 ms |
| Taşınma kolileri | Dacia Sandero (3. nesil makyajlı) (103×82×60) | 0.43 | 6/6 | 6/6 | 0 | 1.00 | 0.75 | 1000 ms |
| Kırılganlar ve market | Dacia Duster (3. nesil) (100×66×71) | 0.40 | 6/6 | 6/6 | 0 | 0.97 | 0.74 | 1000 ms |
| Elektrikli fastback | Polestar Polestar 2 (100×102×45) | 0.42 | 4/4 | 4/4 | 0 | 1.00 | 0.75 | 1000 ms |
| Küçük hatchback, çok eşya | Renault Clio IV (101×65×56) | 0.74 | 4/5 | 4/5 | 0 | 0.54 | 0.56 | 1000 ms |

Sığmayanlar ve öneriler:

- Küçük hatchback, çok eşya: Ayakkabı kutusu → Ayakkabı kutusu: kabin=Arka ayak boşluğu takas/çıkar=[]
