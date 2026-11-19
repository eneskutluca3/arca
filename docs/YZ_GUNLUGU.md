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
