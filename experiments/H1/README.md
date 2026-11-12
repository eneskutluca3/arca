# H1 — AR Ölçüm Doğruluğu

**Hedef:** En uzun kenarı 20–80 cm olan eşyalarda AR ölçümünün ortalama mutlak hatası < 3 cm.

## Yöntem
- En az 10 eşya; her eşyanın en, boy, yüksekliği.
- Gerçek değer: şerit metre (mm hassasiyetinde) ya da üretici ölçüsü.
- Her boyut 3 kez AR ile ölçülür → eşya başına 9 ölçüm.
- Koşullar kaydedilir: ışık (iyi/orta/zayıf), yüzey (desenli/düz).
- Cihaz: iPhone 13 (LiDAR yok), iOS 27.2.

## Hesap
- Hata: `hata = olcum - gercek` (cm)
- Ortalama mutlak hata (MAE) = |hata| değerlerinin ortalaması → H1 ölçütü
- Ayrıca: standart sapma, en büyük hata, boyut bazında (en/boy/yükseklik) MAE.

Veri: `h1_olcumler.csv`. Pilot satırlar (`P` ile başlayan) H1 hesabına katılmaz.
