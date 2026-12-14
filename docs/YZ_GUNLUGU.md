# Yapay Zekâ Kullanım Günlüğü

Proje öneri formu Madde 2.5 ve 9.3 gereği, projede yapay zekâ destekli araçların nerede ve nasıl kullanıldığı burada kayıt altına alınır.
Kullanılan araç: Claude (Anthropic), sohbet ve kod yazma asistanı olarak.

| Tarih | Bölüm | YZ ne yaptı | Ben ne yaptım / kontrol ettim |
|---|---|---|---|
| 06.11.2026 | Planlama | Öneri formuna göre haftalık plan, risk sıralaması ve yedek planlar önerdi | Planı inceledim; kapsamın küçültülmemesine ve A4 homografinin dahil edilmesine karar verdim |
| 09.11.2026 | Kurulum | Xcode, GitHub, iPhone geliştirici modu kurulum adımlarını anlattı | Kurulumu Mac ve iPhone'da kendim yaptım, uygulamayı telefonda çalıştırdım |
| 09.11.2026 | Ölçüm (H1) | `Geometry.distanceCM` fonksiyonunu ve 3 birim testini yazdı; Öklid uzaklığının matematiğini açıkladı | Test örneklerini elle hesaplayıp doğruladım (0, 50, 70 cm); testleri çalıştırdım, hepsi geçti |
| 12.11.2026 | Ölçüm (H1) | AR ölçüm ekranını (`MeasureView`) yazdı; v2'de yönlendirme ekranı, yeşil/kırmızı nişangah ve önce gerçek yüzeye raycast ekledi | Telefonda denedim; "yüzey bulunamadı" sorununu bildirdim; MacBook Air genişliğini ölçtüm (gerçek 30,41 cm, ölçülen 30,5 cm) |
| 12.11.2026 | Proje düzeni | İç içe Git deposu ve iCloud eşitleme sorununu tespit etti, düzeltti; README, plan ve bu günlüğü oluşturdu | Klasörün iCloud dışına taşınmasını onayladım |
| 12.11.2026 | Ölçüm (H1) | Kutu ölçümünü yazdı (3 alt köşe + 1 üst köşe); yatay uzaklık ve ortalama taban yüksekliği formüllerini önerdi; 3 yeni birim testi | Formülleri inceledim; kutu ölçümü testi bekliyor |
| 12.11.2026 | Algoritma | Uç nokta sezgiselini (Crainic vd. 2008) Python'da yazdı: EP üretimi ve izdüşüm, destek (%70) kontrolü, (z, y, x) puanı; 9 birim testi | Algoritmanın mantığını ve matematiğini öğrendim; test sonuçlarını kontrol ettim |
| 12.11.2026 | Uygulama | Eşya listesi, elle giriş formu, JSON kalıcılık ve H1 CSV dışa aktarımını yazdı; 4 birim testi | Xcode'da testleri çalıştırdım; 3 derleme hatasını (eksik import) bildirdim, düzeltildi, 10 test geçti |
| 12.11.2026 | H5 araştırma | Bagaj iç ölçüleri için kaynak araştırması yaptı (üretici kılavuzları, kofferraum.org, ADAC) | Varsayılan modelleme kararını (en dar genişlik + engel kutuları) kabul ettim |
| 12.11.2026 | Servis | FastAPI servisini (/health, /pack) ve 4 servis testini yazdı | — |
| 13.11.2026 | Algoritma | Kısıtları (kırılgan üste, ağır alta, yükleme sırası) ve yerel aramayı yazdı; 9 yeni test | Kuralların matematiksel tanımını inceledim |
| 13.11.2026 | H3 | CP-SAT kesin modelini ve H3 deney betiğini yazdı; kolay ve sıkışık iki örnek seti; kesin çözümlerin geçerliliğini ayrıca doğruladı | Sonuçları ve sınırlılıkları (gevşek üst sınır, yerel optimum) inceledim |
| 13.11.2026 | Algoritma | Yerel aramanın takıldığını tespit etti; arama uzayını sıra + yön tercihi + puan kuralı olarak genişletip benzetimli tavlamaya geçti | Teşhisi ve yaklaşımı onayladım ("en iyisini yapalım") |
| 13.11.2026 | H2, H3 | H2 deney betiğini yazdı; H2 ve H3 deneylerini yeni algoritmayla yeniden çalıştırdı; servisi yeni algoritmaya bağladı | Sonuçları inceledim |
| 13.11.2026 | H6 + öncelik | "Mutlaka bagaja" önceliğini (sözlük sıralı amaç) ve sığmayanlar için öneri motorunu (kabin yeri + çıkarma seçenekleri) yazdı; servis ve uygulamaya ekledi | Kırılgan kutunun neden dışarıda kaldığını sorguladım; küçük eşyaları kabine almayı tercih ettiğimi söyledim → öncelik özelliği bu geri bildirimden çıktı. Davlumbazların demoda abartılı olduğunu fark ettim |
| 14.11.2026 | Algoritma | Amaç fonksiyonuna doğallık ölçütü ekledi (yatıklık + alçak ağırlık merkezi); başlangıç yönünü en yatık yön yaptı; demo bagajını gerçekçi ölçülere çekti; önce/sonra görseli | Dizilimden memnun olmadığımı ve "hiçbir şey değişmemiş" olduğunu söyledim; sonucu görsel üzerinden değerlendirdim |
| 14.11.2026 | 3B görünüm | 3B ekranı baştan yazdı: gerçekçi bagaj, eşya türleri, kayarak yükleme animasyonu, oynat düğmesi, insan diliyle konum tarifi | "Mümkün olan her şeyi iyileştirelim" dedim |
| 18.11.2026 | Uçtan uca bağlantı | iPhone ↔ Mac servisi bağlantısını yazdı (PackService, ayarlar ekranı, bagaj seçimi, yerel ağ izinleri, run_server.sh); 3 yeni iOS testi | Vize demosu için 'ölçtüm → plan çıktı' akışını istedim |
| 19.11.2026 | Doğrulama | Ekran kontrolüyle (izinle) testleri çalıştırdı (14/14), uygulamayı simülatörde başlatıp örnek eşyalarla uçtan uca planı denedi | İzin verdim; sonucu ekranda gördüm |
| 19.11.2026 | Ara rapor (vize) | Bölümün Ek-2 Ara Rapor Değerlendirme Formunu doldurdu (tamamlanan işler, sorunlar ve çözümler, sonraki plan); Ek A ayrıntıları hazırladı: sistem şeması, H1–H6 durum tablosu, H2/H3 tabloları (depodaki deney sonuçlarından), uygulama ekran görüntüsü, YZ beyanı, kaynakça | Hocanın slaytlarını, rapor şablonunu ve kurallar belgesini verdim; raporu okuyup onaylayacağım, tarihi ve ifadeleri kontrol edeceğim |
| 19.11.2026 | H5 veritabanı + bagaj ölçme | Üretici kaynaklarından 22 aracın bagaj ölçülerini topladı (kaynak bağlantılarıyla), CSV → SQLite üreten ve doğrulayan Python modülünü ve 6 testini yazdı; iOS'ta veritabanı okuma, araç seçme ekranı, 5 noktalı AR bagaj ölçümü ve 6 testi yazdı | Devam onayı verdim; Xcode'da testleri çalıştırıp sonucu kontrol edeceğim; kendi bagaj ölçümünü bir araçta deneyeceğim |
| 19.11.2026 | A4 homografi ölçümü | Homografi (normalleştirilmiş DLT) ve A4 ile yüz ölçümü kodunu, fotoğraf üstünde köşe işaretleme ekranını (büyüteç, sürükleme), kamera/galeri seçimini ve 10 testini yazdı; aynı yöntemin Python karşılığıyla Monte Carlo hata benzetimi yaptı; benzetimde 60°'de kâğıt yönünün yanlış bulunduğunu fark edip EXIF odak uzaklığıyla gerçek en/boy oranını hesaplayan çözümü ekledi | Devam onayı; gerçek fotoğraflarla deneme ve şerit metre karşılaştırması bende |
| 19.11.2026 | Algoritma gerçekçiliği | Teşhis yaptı (eski demo bagajına 8 eşyanın matematiksel olarak sığmadığını CP-SAT ile gösterdi); yumuşak eşya kuralı, kırılgan için sert zemin, ağırlık toleransı, ters yön denetimi, sağlamlık ölçütü ekledi; öneri motorunu (kabin → takas → çıkarma) yeniden yazdı; 10 gerçekçi senaryo ve bağımsız kalite denetimi + testleri yazdı; demoyu Duster'a taşıdı | Simülatörde denedim ve planı mantıksız buldum (kırılgan kutu laptop çantasının üstünde, saçma öneriler); laptop çantasının ezilmemesi gerektiğini söyledim → yumuşak/kırılgan kuralları bu geri bildirimden çıktı |
| 19.11.2026 | Yoğun bagaj hızı | Aday konumları sıralayıp ilk geçerliyi alan hızlandırmayı (2 s'de ~705 → ~3.350 iterasyon) ve süre politikasını ekledi; "hepsinin sığdığı bilinen" yoğun örneklerle kıyas yaptı (12 eşya %90 doluluk, kurallı: %20 → %35) | Uygulamanın asıl çok dolu, zor durumlar için gerekli olduğunu söyledim; kurallı yoğun durum hâlâ zayıf, geliştirme sürecek |
| 22.11.2026 | H5 genişletme | 7 yeni model ekledi (29); yükseklik yayımlanmayan 5 model için hacimden yükseklik tahminini (0,93 güvenlik katsayısı, 8 araçla doğrulama) ve testlerini yazdı | Daha fazla araç istedim; tahmini modelleri fırsat bulursam kendim ölçeceğim |
| 23.11.2026 | Yoğun bagaj algoritması | Kurallara uyan çözümü kesin bilinen adil kıyas seti kurdu (180 örnek); eski kod çözücünün doğru sırayla bile çözümlerin yarısını kuramadığını gösterdi; maksimal boş alan (EMS) kod çözücüsünü, kırılgan/yumuşak için tavana yakın yerleştirmeyi, GRASP dalışlarını ve 4 çekirdekli paralel portföyü yazdı; işe yaramayan denemeleri (best-fit, DFTRC, DFS) de kayda geçirdi; tüm eşyaların kurallara uyarak yerleştiği oran %47 → %62, ihlal 0 | Tam yetki verdim; uygulamanın asıl çok dolu bagajlar için gerekli olduğunu söyledim |
| 23.11.2026 | 3B animasyon | Yükleme animasyonunu insan hareketine benzetti: hedef hayaleti, kaldırma–eğik taşıma–itme–bırakma–oturma; geri adımda eşyanın çıkması; hız (0,5×/1×/2×), adım kaydırıcısı, baştan başla, yerine oturunca titreşim | Animasyonun hâlâ istediğim gibi olmadığını söyledim; simülatörde deneyip geri bildirim vereceğim |
| 30.11.2026 | Çok dolu bagaj (gerçek eşyalar) | Gerçek eşya kataloğuyla %75–90 dolu 64 örneklik kıyas kurdu; sert modelde %90'da hiçbir örneğin geometrik olarak bile çözülemediğini gösterip yumuşak eşya sıkıştırmayı (%20) ekledi; kuralları (kırılgan, yumuşak, ağır, ≥%70 destek) içeren CP-SAT modelini ve onarımı yazıp portföye kattı; kıyas betiğindeki bir ad çakışmasını (kuralsız çözümün uygulama sütununa karışması) kendisi bulup düzeltti; %80–90'da 23 zor örneğin 21'inde uygulamanın 2 s'de kurallı CP-SAT'ın 20 s'lik sonucuna ulaştığını gösterdi; örnek eşyaları %86 dolu Duster yüküne çevirdi | Düşük dolulukta uygulamaya gerek olmadığını, asıl değerin çok zor koşullarda olduğunu söyledim |

## 2.12 — Araç modeli kaldırıldı, bagaj görünümü yenilendi; kırılgan kuralı sıkılaştırıldı
- Enes aracı istemedi: SUV modeli geri alındı, yalnız bagaj alanı "ürün görseli" gibi yeniden tasarlandı.
- Hata (Enes'in bulduğu): eşya, kırılgan laptop çantasına değmeden yukarısına konabiliyordu. Kural artık:
  kırılgan eşyanın yukarısı tamamen boş (packing.py `_above`, quality.py denetimi, tests/test_fragile_clear.py).
- 3B düzeltmeleri: 60/40 koltukta 2+1 başlık, çanta sapı enine, halı dokusu sakinleştirildi.
- 2.12 (gece): İnce kırılgan eşyalar (laptop çantası vb., en ince kenar < ortanca kenarın %60'ı) artık yalnız düz yatırılır
  (models.Item.lies_flat). Enes'in bulduğu hata: laptoplar dik konup iki eşya arasına sıkıştırılıyordu. Test: tests/test_flat_fragile.py.
- Ana ekran yeniden tasarlandı: araç kartı, eşya türü simgeleri, renkli işaretler, altta sabit plan düğmesi + doluluk çubuğu.

## 3.12 — Kullanıcının kendi aracı
- "Aracımı ekle": marka, model, kasa, bagaj ölçüleri (elle ya da kamerayla). Araç varsayılan olarak yalnız telefonda kalır.
- İsteğe bağlı "Herkesle paylaş": araç servise gönderilir (POST /vehicles/community, data/community_vehicles.json)
  ve tüm kullanıcıların araç listesinde, markasının altında "Kullanıcı ekledi" etiketiyle görünür.
  Aynı araç neredeyse aynı ölçülerle tekrar paylaşılırsa yeni kayıt açılmaz. Test: tests/test_community.py.
- Deney kılavuzu (H1, A4, H4, H5) Claude ile hazırlandı; analiz betikleri: experiments/H1/analiz.py, experiments/H4/analiz.py
  (CSV → SONUC.md). H4 için araç yerine yerde bantla Duster bagajı düzeneği; elle/plan sırası dönüşümlü.
- Yükleme modu (LoadingModeView): plan ekranında "Yükle" → tam ekran, adım adım büyük yazı, "Yerleştirdim" düğmesi,
  kaydırarak ileri/geri, Türkçe sesli anlatım (AVSpeechSynthesizer), ekran kararmaz, sonda özet ve sığmayanlar.
- Kırılganın üstüne ne konabilir (Enes'in önerisi): her kırılgan eşya için "Hiçbir şey / Hafif eşya / Her şey".
  Hafif = en fazla 3 kg; ağırlığı girilmemişse yalnız yumuşak ya da 15 L'den küçük eşya. Varsayılan: laptop, tablet,
  kamera gibi elektronik → hafif eşya; cam, vazo, tabak → hiçbir şey. Sunucu: Item.top_load + can_carry (packing,
  CP-SAT, kural denetimi). Test: tests/test_top_load.py. Amaç: laptopun üstündeki sütunun tamamen boşa gitmemesi.
- 3B'de bagajın üstü kasa tipine göre (Enes'in fark ettiği: koltuk her araçta bagaj yüksekliğinde çiziliyordu):
  sedan → koltuk görünmez, halı kaplı ara duvar + kapalı bagaj kapağı; hatchback/SUV → raf hizasında koltuk + ince
  bagaj rafı; station → sarmal bagaj örtüsü; yükseklik ağza kadar ölçülmüşse ya da MPV → raf yok, koltuk sırtı
  bagajdan alçak (en fazla 64 cm). TrunkShape.top, Vehicle.topStyle.
- Enes'in önerileri (3.12 gece): spor çantasının sapları boyuna; bavullara 4 döner tekerlek, gömülü çekme kolu ve
  yan sap (ayrıntılar eşyanın ölçüsü içinde kalır). Yeni kural "Kapağa yakın" (8. kural, Item.access): işaretli
  eşyanın önü ve üstü boş kalır, kapak açılınca hiçbir şey kaldırmadan alınır. Sunucu (packing, CP-SAT, quality
  "erisim") ve uygulama (form, işaret, yükleme modu). Test: tests/test_access.py.
- Paylaşılan araçlar için doğrulama (Enes'in önerisi): (1) paylaşırken otomatik kontrol — kasa tipine göre makul ölçü
  aralığı (dışındaysa ret), herkese açık için dayanak şartı (kamerayla ölçüm ya da üretici hacmi), hacim/ölçü ve
  veritabanıyla tutarlılık (uyarı; kullanıcı "Yine de paylaş" diyebilir); (2) topluluk onayı — kayıt "Doğrulanmadı"
  başlar, başka bir cihazdan onay (ya da aynı aracı yakın ölçüyle paylaşma) "Doğrulandı" yapar; kendi aracını
  onaylayamaz; 3 "ölçü yanlış" bildirimi (onaydan fazlaysa) kaydı gizler. Market poşeti denemesi Enes'in isteğiyle
  geri alındı (ilk hali). Testler: tests/test_community.py.
- AR ölçüm v4 (3.12 akşam; Enes iPhone 13'te denedi: "nişangah geç yeşil oluyor, ~10 cm hata"): LiDAR'sız telefonda
  her köşe için yüzey aramak yavaş ve gürültülüydü (özellikle üst köşede ışın arka zemine çarpıyordu). Yeni yöntem:
  zemin ilk köşede bir kez bulunur; sonraki alt köşeler kamera ışınının zemin düzlemiyle kesişimi; üst köşe 3. köşeden
  yükselen dikey doğrunun ışına en yakın noktası. Son 6 karenin ortalaması; kılavuz çizgiler ve sonuçta tel çerçeve.
  Testler: RayGeometryTests.

## 9.12 — Enes'in önerileri: yan cepler, alternatif yerleşimler, "bunun yeri burası olmasın"
- Yan cepli bagaj: en geniş yer biliniyorsa bagaj o genişlikte çizilir, iki yana tekerlek davlumbazı engeli konur
  (konum varsayımı: derinliğin %27'sinden, %47'si kadar, yükseklik min(25 cm, H/2)); davlumbazın önü/arkası
  kullanılır. Araç ekleme formunda "En geniş yer", kamerayla bagaj ölçümünde isteğe bağlı 2 nokta, topluluk
  paylaşımında genislik_max. Test: tests/test_side_pockets.py.
- Alternatif yerleşimler (alternatives.py): aynı sayıda eşyayı (≥ %98 hacim) sığdıran, kurallara uyan ve en iyi
  plandan belirgin farklı (ortalama ≥ 10 cm, sağ-sol aynası sayılmaz) 1–2 plan: "Daha dengeli", "Öncelikliler önde"
  ya da "Daha az üst üste" (o açıdan gerçekten iyi değilse "Farklı yerleşim"). Süreye ~0,4 s ekler.
- Kullanıcı yönlendirmesi: 3B'de eşyaya dokununca "Yerini değiştir": daha öne/arkaya/sola/sağa/alta/üste, bu konuma
  koyma, kabine al. Sunucuda Item.zone / Item.avoid (kural denetiminde "kullanici"); eşit iyi adaylar arasında
  önceki plana en çok benzeyen seçilir (diğer eşyalar yerinde kalır). Uygulama ne değiştiğini söyler, geri alınabilir.
  Test: tests/test_alternatives.py.
- Yapılmayanlar (raporda gelecek çalışma): sedanda dar bagaj ağzı, eğik kapak/koltuk, taban altı bölme.
- 11.12: "Bu bagajda olmalı" (Enes'in önerisi): plandan sonra sığmayan eşyanın kartındaki düğmeyle eşya öncelikli
  yapılıp yeniden planlanır; listede de "Mutlaka bagaja" işaretlenir. Uygulama sonucu söyler ("artık bagajda; yerine
  dışarıda kalan: …" ya da "öncelikli yapıldı ama yine sığmadı").
- 11.12: Şekil alabilen eşya (Enes'in önerisi: "poşetin şekli kolayca değişir, büyük etkisi olmamalı"): poşet, torba,
  yorgan, mont… adından otomatik (formdan değiştirilebilir). Amaç fonksiyonu sözlük sırası: (öncelikli hacim, SERT
  eşya hacmi, şekil alabilen hacim, doğallık) → poşet hiçbir zaman bir bavulun yerini almaz. Şekil alabilen eşya
  hacmi korunarak 11 biçimde (taban a·b katı, yükseklik 1/(a·b); kenar 0,55–1,7 katı) son boşluklara girer; sırada
  sona konur. Planda "Şekil vererek koyun" işareti, yükleme modunda boşluğun ölçüsü söylenir. Test:
  tests/test_deformable.py (60×50×18'lik boşluğa 40×25×30'luk poşet yassılaşarak girer).
| 14.12.2026 | Deney kılavuzu + H2/H3 | Deney kılavuzunu güncelledi (AR v4 adımları, 14–17 Aralık takvimi, deneme sayısı); H2'yi servisin son hâliyle uçtan uca yeniden ölçtü, 15 eşyada 3,06 s bulunca öneri süresini planın bıraktığı süreyle sınırladı (en kötü 2,62 s); H3'ü ve gerçekçi senaryoları paralel portföyle yeniden çalıştırdı | Ölçümleri (H1, A4, H4, H5) kendim yapacağım; ölçülecek eşyaları ve yaklaşık ölçülerini istedim |
| 14.12.2026 | Final raporu | Bölümün rapor şablonuyla final raporu taslağını yazdı (giriş, literatür, gereksinimler, tasarım, algoritmaların matematiği, testler, H2/H3/senaryo sonuçları, sonuç, kaynakça, ekler); güncel sistem şeması ve H2 grafiği; H1/H4/H5 için sarı yer tutucular | Taslağı okuyup kontrol edeceğim; deney sonuçları gelince yer tutucular doldurulacak; otomatik ölçümün "gelecek çalışmalar"da kalmasına karar verdim |
| 14.12.2026 | H1 / A4 ölçümleri | Ölçüm adımlarını yazdı, değerleri kaydetti (h1_olcumler.csv), hatalı girişleri Enes'in düzeltmesiyle güncelledi ve analiz etti: H1 aralık içi 90 ölçüm, ortalama mutlak hata 0,64 cm; A4 12 ölçüm, 0,89 cm. Büyük yüzeylerde ölçünün yarıya düşmesine yol açan "kutunun üstünü zemin sanma" hatasını (en alttaki düzlemi / zemin sınıfını seçerek) ve debugger altında Metal çökmesini (gölgesiz varlıklar) düzeltti; düz beyaz zeminde uyarı ekledi | Ölçümleri şerit metre, kamera ve A4 ile yaptım; düz beyaz zeminin sınırlılık olarak raporlanmasına, otomatik (LiDAR) ölçümün gelecek çalışmalara kalmasına karar verdim |
| 14.12.2026 | Logo ve açılış ekranı | Uygulama ikonu için ChatGPT'ye verilecek istemi yazdı (kendi SVG denemelerini beğenmedim); ChatGPT'nin ürettiği ikonu ve benim çizdiğim ARCA yazısını uygulamaya ekledi; açılış animasyonunu (lacivert zemin, yazının çizilmesi, araba, stop lambaları) SwiftUI'da yaptı; kapak açılma animasyonunu beğenmediğim için kaldırdı | İkon ve açılış görselleri ChatGPT ile üretildi, hangisinin kullanılacağını ben seçtim; ARCA yazısını kendim tasarladım; açılış ekranının tasarımını (storyboard) ben verdim |
| 14–15.12.2026 | Arayüz | Seçerek ekleme (örnek / kayıtlı eşyalar), "Kayıtlı eşyalarım" kütüphanesi, boş listede tüm ekleme yolları; ana ekrana yumuşak geçiş; servis adresi için varsayılan + yedek adres ve hata ayrıntısı; marka renkleri (lacivert zemin, mavi vurgu; turuncu yerine benim seçtiğim yeşil — ikondaki eşyaları ışık/gölgeyi koruyarak yeşile boyadı); açık mod için düz üç renk; plan ekranında okunmayan başlık ve 3B renkleri; iPhone Yansıtma ile ekranları gezip eksikleri listeledi; 36/36 test | Renk (yeşil), başlık ("Bagajım"), geçiş tarzı ve neyin değişeceğine ben karar verdim; testleri Xcode'da çalıştırdım |
