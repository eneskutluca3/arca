# Yapay Zekâ Kullanım Günlüğü

Proje öneri formu Madde 2.5 ve 9.3 gereği, projede yapay zekâ destekli araçların nerede ve nasıl kullanıldığı burada kayıt altına alınır.

**Kullanılan araçlar:** Claude (Anthropic), sohbet ve kod yazma asistanı olarak; ChatGPT, logo görseli için.

**Çalışma biçimi:** Projenin konusunu, kapsamını, kurallarını ve tasarımını ben belirledim. Kod, bu kararlara göre Claude ile yazıldı. Çıkan her sürümü iPhone 13'te ve simülatörde denedim, hataları bulup düzelttirdim. H1, A4 ve H4 deneylerinin fiziksel ölçümlerini kendim yaptım.

## 1. Projeye katkım

### Problem, kapsam ve ürün kararları

- Üç proje önerisi hazırlayıp danışmanıma sundum, bagaj yükleme asistanını seçtim, öneri formunu istenen düzeltmelerle son hâline getirdim ve projeye Arca adını verdim.
- Kapsamı küçültmemeye ve öneri formundaki her hedefi (H1–H6 ve A4 ölçümü) gerçekleştirmeye karar verdim.
- Uygulamanın asıl değerinin çok dolu bagajda olduğunu belirledim; algoritma çalışmasını bu yöne çevirdim.
- 3B görünümde araç modeli yerine yalnız bagajın gösterilmesine, yükleme modunun ve önerilerin nasıl çalışacağına karar verdim.

### Yazılımın geliştirilmesindeki rolüm

Kodu Claude yazdı; neyin, hangi kurala göre yazılacağını ve sonucun kabul edilip edilmeyeceğini ben belirledim.

- Xcode, GitHub ve iPhone kurulumunu yaptım; derleme hatalarını takip ettim, testleri Xcode'da çalıştırdım.
- Mesafe fonksiyonunun test örneklerini elle hesaplayıp doğruladım.
- Uç nokta algoritmasının mantığını ve matematiğini öğrendim; bagajın nasıl modelleneceğine karar verdim.
- Yerleştirme planlarını inceleyip mantıksız sonuçları sorguladım. Algoritmadaki birçok kural bu incelemelerden çıktı:

| Gözlemim veya önerim | Projedeki karşılığı |
|---|---|
| Kırılgan kutunun neden dışarıda kaldığını sorguladım | "Mutlaka bagaja" önceliği |
| Küçük eşyaların kabine alınmasını önerdim | Öneri motorunun çıkış noktası |
| Kırılgan kutunun laptop çantasının üstüne konduğunu gördüm, çantanın ezilmemesi gerektiğini belirttim | Yumuşak eşya kuralı ve kırılgan için sert zemin kuralı |
| Planların doğal görünmediğini fark ettim | Doğallık ölçütü |
| Asıl değerin çok dolu bagajda olduğunu belirledim | Yoğun bagaj yöntemleri ve yumuşak eşya sıkıştırma |
| Kırılgan çantanın üstüne eşya konabildiğini ve laptopların dik konduğunu buldum | Kırılgan ve yerleşim hatalarının düzeltilmesi |
| iPhone 13'te ölçümün yavaş ve yaklaşık 10 cm hatalı olduğunu buldum | AR ölçümünün yeni sürümü |

Önerdiğim diğer özellikler: "Kırılganın üstüne ne konabilir" seçeneği, "Kapağa yakın" kuralı, yan cepli bagaj, alternatif yerleşimler, "bunun yeri burası olmasın" yönlendirmesi, "Bu bagajda olmalı" düğmesi, poşet gibi şekil alabilen eşyalar, kullanıcıların paylaştığı araçların doğrulanması.

### Deneyler

- **H1 ve A4:** Ölçümlerin tamamını şerit metre, kamera ve A4 kâğıdıyla yaptım. Büyük kutularda yüksekliğin yarıya düştüğü hatayı bu ölçümlerde buldum.
- **H4:** Düzeneği kurdum, eşyaları seçip ölçtüm; elle ve planla yüklemeyi, deneme sayısını, süreyi ve ihlalleri ölçtüm. Tablo 20'yi ve sonuç metnini yazdım.

### Tasarım

- ARCA yazısını (RC harflerinin >< biçimi) tasarladım; kalınlığını, harf aralığını ve animasyonunu seçtim.
- İkonu ChatGPT ile üretip seçtim; renklerini tarif ettim, çizim hatalarını bulup düzelttirdim.
- Tema sisteminin nasıl çalışacağını, açılış ekranını, renkleri ve titreşimin hangi anlarda olacağını belirledim.

### Rapor ve sunum

- Ara raporu kontrol edip teslim ettim; final raporu taslağını okuyup düzelttim, H4 bölümünü (sonuçlar, özet ve abstract dahil) yazdım.
- Sunumu ben yapacağım.

## 2. Ayrıntılı kayıt

| Tarih | Bölüm | Benim katkım | Yapay zekânın katkısı |
|---|---|---|---|
| Ekim 2026 | Konu ve öneri formu | Üç proje önerisini hazırlayıp danışmanıma sundum; bagaj yükleme asistanını seçtim; istenen düzeltmeleri (kısa problem tanımı, algoritma şeması, isim) yaptım; Arca adını verdim | Konu fikirleri ve öneri formu taslaklarında yardım etti |
| 06.11.2026 | Planlama | Konuyu ve kapsamı belirledim; kapsamı küçültmeme ve A4 ölçümünü dahil etme kararını verdim | Haftalık plan ve risk listesi önerdi |
| 09.11.2026 | Kurulum | Xcode, GitHub ve iPhone kurulumunu yaptım; test örneklerini elle hesaplayıp doğruladım | Kurulum adımlarını anlattı; mesafe fonksiyonunu ve testlerini yazdı |
| 12.11.2026 | Ölçüm (H1) | Telefonda denedim, "yüzey bulunamadı" sorununu buldum; ilk doğrulama ölçümünü yaptım (MacBook Air: gerçek 30,41 cm, ölçülen 30,5 cm) | AR ölçüm ekranını ve kutu ölçümünü kodladı |
| 12.11.2026 | Algoritma, servis, uygulama | Bagajın nasıl modelleneceğine karar verdim; algoritmanın mantığını ve matematiğini öğrendim; derleme hatalarını bildirdim | Uç nokta algoritmasını, eşya listesini, servisi ve testlerini kodladı; bagaj ölçüsü kaynaklarını araştırdı |
| 13.11.2026 | Algoritma, H2/H3 | Kırılgan kutunun neden dışarıda kaldığını sorguladım, "mutlaka bagaja" önceliği bundan çıktı; küçük eşyaların kabine alınmasını önerdim, öneri motoru bundan doğdu; demodaki davlumbazların abartılı olduğunu fark ettim | Kuralları, kesin modeli (CP-SAT), benzetimli tavlamayı ve deney betiklerini kodladı |
| 14.11.2026 | Plan kalitesi, 3B | Planların doğal görünmediğini fark edip düzelttirdim; 3B görünümde ne olacağını belirledim ve sonucu görsel üzerinden değerlendirdim | Doğallık ölçütünü ve 3B plan ekranını kodladı |
| 18–19.11.2026 | Bağlantı, ara rapor | Vize demosunun akışını istedim; şablonu ve kuralları verdim; ara raporu kontrol edip teslim ettim | iPhone–servis bağlantısını kodladı; ara rapor formunu verdiğim belgelere göre doldurdu |
| 19.11.2026 | Veritabanı, A4, kurallar | Simülatörde kırılgan kutunun laptop çantasının üstüne konduğunu buldum; yumuşak eşya ve sert zemin kuralları bu gözlemden çıktı; asıl değerin çok dolu bagajda olduğunu belirledim | 22 aracın bagaj ölçülerini kaynaklarıyla topladı; A4 homografi ölçümünü, hata benzetimini ve yeni kuralları kodladı |
| 22–23.11.2026 | Veritabanı, yoğun bagaj | Algoritmayı çok dolu bagajlara yönlendirdim; araç sayısının artırılmasını ve yükleme animasyonunun gerçek insan hareketine benzemesini istedim, geri bildirim verdim | 7 araç daha ekledi; yoğun bagaj için yeni yöntemleri ve paralel portföyü kodladı |
| 30.11.2026 | Çok dolu bagaj | Düşük dolulukta uygulamaya gerek olmadığını, asıl değerin zor koşullarda olduğunu belirledim | Gerçek eşyalarla kıyas yaptı; yumuşak eşya sıkıştırmayı ve kurallı CP-SAT'ı kodladı |
| 02.12.2026 | 3B, kırılgan kuralı | Kırılgan çantanın üstüne eşya konabildiği ve laptopların dik konduğu hatalarını buldum; araç modelinin kaldırılmasına karar verdim; ana ekranın yeniden tasarlanmasını istedim | Bagaj görünümünü yeniden çizdi; bildirdiğim hataları düzeltti |
| 03.12.2026 | Kendi aracı, yükleme modu | "Kırılganın üstüne ne konabilir" seçeneğini, "Kapağa yakın" kuralını, paylaşılan araçların doğrulanmasını ve eşya ayrıntılarını (bavul tekerleği, çanta sapları) önerdim; koltuğun her araçta yanlış çizildiğini ve iPhone 13'te ölçümün yavaş ve yaklaşık 10 cm hatalı olduğunu buldum | Araç ekleme ve paylaşmayı, yükleme modunu, yeni kuralları ve AR ölçümünün yeni sürümünü kodladı |
| 09–11.12.2026 | Yeni özellikler | Yan cepli bagajı, alternatif yerleşimleri, "bunun yeri burası olmasın" yönlendirmesini, "Bu bagajda olmalı" düğmesini ve şekil alabilen eşyaları önerdim | Önerdiğim özellikleri kodladı |
| 14.12.2026 | Deneyler, rapor | H1 ve A4 ölçümlerinin hepsini yaptım; büyük kutularda yüksekliğin yarıya düştüğü hatayı buldum; düz zeminin sınırlılık, otomatik ölçümün gelecek çalışma olmasına karar verdim; rapor taslağını okuyup düzelttim | Deney kılavuzunu güncelledi; H2/H3'ü yeniden çalıştırdı; final raporu taslağını yazdı |
| 14–15.12.2026 | Logo, açılış, arayüz | İkonu ChatGPT ile üretip seçtim; ARCA yazısını ve açılış ekranını tasarladım; renk, başlık ve geçiş kararlarını verdim; testleri Xcode'da çalıştırdım | Logo için ChatGPT istemi yazdı; açılış ekranını ve arayüz düzeltmelerini kodladı |
| 15–16.12.2026 | Tema sistemi | Sistemin nasıl çalışacağını belirledim: Paint'teki gibi renk seçme, kaydırmalı renk çubuğu, uyarıların ve 3B eşya renklerinin temaya uyması, tema sırası, varsayılanın Lacivert ve "Telefona göre" olması; her değişikliği iPhone 13'te deneyip hataları buldum (eski renkte kalan ekranlar, kayan renk çubuğu, animasyonlu bagaj satırı) | Tema sisteminin kodunu yazdı (5 tema, renk çubuğu, renklerin temadan türetilmesi) |
| 16.12.2026 | Logo | İkonun korunmasına, gece laciverti zemine, mavi tonlu eşyalara ve koyu logoya karar verdim; stop lambalarındaki halkaları, kayan üst kutuyu ve ortalanmamış bavul sapını fark edip düzelttirdim | İkonu tarif ettiğim renklere göre yeniden renklendirdi |
| 16.12.2026 | ARCA yazısı | Yazıyı tasarladım (RC harflerinin >< biçimi); kalınlığını, harf aralığını ve animasyonu seçtim | Yazıyı kodda çizilebilir hâle getirdi ve çizilme animasyonunu kodladı |
| 16.12.2026 | Açılış ve titreşim | Açılıştaki beyaz ekranı, saatin anlık siyaha dönmesini ve takılmayı iPhone 13'te buldum; sentezlenmiş motor sesi yerine titreşimi seçtim ve hangi anlarda olacağına karar verdim | Bildirdiğim açılış sorunlarını düzeltti; titreşimleri kodladı |
| 16–17.12.2026 | H4 deneyi | Düzeneği kurdum; eşyaları seçip ölçtüm; elle ve planla yüklemeyi, deneme sayısını, süreyi ve ihlalleri ölçtüm; Tablo 20'yi ve H4 sonuç metnini (sonuçlar, özet, abstract dahil) yazdım | Uygulamanın 5 senaryo için planlarını çıkardı ve kuralsız CP-SAT ile üst sınırları hesapladı |
| 17.12.2026 | Rapor ve sunum | Raporu düzenleyip kontrol ettim; ekran görüntülerinin eklenmesine, depo bağlantısına ve deponun herkese açılmasına karar verdim; slaytlardaki H4 sonuçlarını ben dolduracağım | Ekran görüntülerini alıp Ek C'ye ekledi, biçim düzeltmeleri yaptı, slayt taslağını hazırladı |