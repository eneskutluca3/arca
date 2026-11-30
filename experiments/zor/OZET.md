# Çok dolu bagaj — gerçek eşyalarla (30.11.2026)

**Soru (Enes):** "Bu doluluk oranında (%60) uygulamaya gerek yok, elle dizerim. Önemli olan çok zor
koşullarda iyi çalışması." Bu klasör tam bunu ölçer: gerçek eşya kataloğu (bavul, koli, çanta, su, poşet,
yorgan…), 4 araç (Clio 4, Sandero 3, Duster 3, XC40), eşya hacmi bagaj hacminin %75 / %80 / %85 / %90'ı,
her hücrede 16 örnek. Uygulamanın gerçek ayarı: yöntemler 2 s, tüm kurallar (1–7).

## 1. Sert eşya modeliyle (sıkıştırma yok) — `SONUC_sikistirmasiz.md`
Kesin çözücü (CP-SAT, 30 s, yalnız geometri) bile %80'de 16 örneğin 7'sini, %90'da HİÇBİRİNİ çözemedi.
Gerçekte çanta / poşet / yorgan bastırılarak boşluğa sokulur → model eksikti.

## 2. Yumuşak eşya %20 sıkıştırılabilir — `SONUC_sikistirmali.md`
Kırılgan olmayan yumuşak eşyanın yüksekliği en fazla %20 ezilebilir (models.SQUEEZE = 0,8). Amaç fonksiyonu
yerleşen kutu hacmini saydığı için sıkıştırma yalnız gerektiğinde seçilir; plan ekranında "biraz bastırarak
yerleştirin" yazar. Geometrik olarak çözülebilir örnek sayısı arttı (%80: 7 → 11, %90: 0 → 4–5).

## 3. Kurallı CP-SAT portföye eklendi — `SONUC_cpsat.md`, `cpsat_rules.py`
| Eşya hacmi / bagaj | Geometrik çözülebilir | Eski (19.11) | Portföy (23.11) | + CP-SAT (uygulama) |
|---|---|---|---|---|
| %75 | 14/16 | %86 | %93 | **%100** |
| %80 | 11/16 | %45 | %73 | **%82** |
| %85 | 8/16 | %12 | %12 | %12 |
| %90 | 4/16 | %0 | %0 | %0 |
(Yüzdeler: geometrik olarak çözülebilir örneklerde tüm eşyaların kurallara uyarak yerleştiği oran. Kural ihlali: 0.
"Eski" sütunu sıkıştırmalı modelde eski yöntemdir.)

## 4. Asıl bulgu: "geometrik olarak sığar" ≠ "kurallara uyarak sığar" — `kurali_cozulebilir.json`
%85–90'da başarı düşük görünüyor; ama bu örneklerin çoğunda tüm eşyalar ANCAK kurallar çiğnenirse sığıyor
(ör. 20 kg bavul 8 kg kabin bavulunun üstüne, koli cam eşyanın üstüne). Kuralları içeren CP-SAT modeline
(cpsat_rules.py) 20 s verildi ve uygulamanın 2 s'lik sonucuyla karşılaştırıldı (%80–90, geometrik çözülebilir 23 örnek):

| | Örnek |
|---|---|
| Uygulama (2 s) = kurallı CP-SAT (20 s) | **21** |
| Uygulama daha çok eşya yerleştirdi (çok taşıyıcılı destek) | 1 |
| Uygulama 1 eşya az yerleştirdi | 1 |

Yani çok dolu bagajda uygulama, kurallara uyan en iyi yerleşime (bu modelin bulabildiği kadarıyla) 2 s'de ulaşıyor;
sığmayan eşya varsa bunun nedeni çoğunlukla kurallardır ve öneri kartı (kabin / çıkarma) devreye girer.
Sınırlılık: kurallı CP-SAT modeli desteği TEK taşıyıcıyla ister (uygulamanın denetimi birden çok taşıyıcıyı da
kabul eder), bu yüzden bulduğu değer kurallı optimum için bir ALT sınırdır; 20 s'de optimallik her örnekte kanıtlanmadı.
Konteynerde CP-SAT 1 iş parçacığıyla çalıştı; Mac'te 4 iş parçacığı kullanır (sonuçlar Mac'te en az bu kadar iyidir).

## 5. Örnek eşyalar / demo
Uygulamanın örnek eşyaları artık Duster bagajının %86'sı (10 eşya, ≈ 403 L): kurallarla hepsinin sığdığı CP-SAT
ile kanıtlandı, uygulama 4 denemenin 4'ünde 2 s'de buldu (spor çantası 30 → 24 cm bastırılarak).
