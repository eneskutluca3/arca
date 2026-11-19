# Arca — Haftalık Plan

Dönem sonu: 18 Aralık 2026. Kapsam formdaki gibi eksiksiz (H1–H6 + A4 homografi ölçümü).
Her hafta bir sprint; hafta sonunda çıktı GitHub'a gönderilir.

| Hafta | Tarih | Hedef | Biten H | Hafta sonu çıktısı | Yedek plan | Durum |
|---|---|---|---|---|---|---|
| 0 | 6–8 Kas | Kurulum: Xcode, GitHub, proje iskeleti | – | Telefonda çalışan boş uygulama | – | ✅ |
| 1 | 9–15 Kas | **Risk 1:** ARKit ölçümü (iki nokta → kutu en/boy/yükseklik), elle giriş; Python veri modeli + uç nokta sezgiseli; H1 ilk tur; araç ölçü kaynağı araştırması | H1 (ilk tur) | Telefonla ölçülen eşya listesi, eşyaları yerleştiren Python algoritması, H1 tablosu v1 | Hata > ±3 cm ise ortalama alma / yüzey iyileştirme; olmazsa elle giriş ana yöntem, H1 dürüstçe raporlanır | 🟡 Devam |
| 2 | 16–22 Kas | **Risk 2:** 3B görselleştirme + iPhone → FastAPI bağlantısı; H2 süre testi | H2 | Ölç → gönder → 3B plan akışı | SceneKit zorlarsa three.js sayfası (WKWebView) | ⏳ |
| 3 | 23–29 Kas | Kısıtlar (ağır alta, kırılgan üste, dik durma, engel kutuları, yükleme sırası), yerel arama, CP-SAT karşılaştırması | H2, H3 | H2/H3 tabloları ve grafikleri | CP-SAT yavaşsa n ≤ 6–8 ve temel kısıtlar | 🟢 Öne çekildi: kısıtlar + YA + CP-SAT + H3 ilk sonuç bitti (13.11) |
| 4 | 30 Kas–6 Ara | 20 araçlık SQLite DB, kendi bagajını ölçme, sığmayan eşya önerileri, **A4 homografi ölçümü**, H4 düzeneği + pilot; 6 Ara özellik dondurma | H5, H6 | Özellikleri tamam uygulama | Veri bulunamazsa izinli araçlarda kendi ölçümümüz | ⏳ |
| 5 | 7–13 Ara | H4: ≥5 senaryo, sonuç analizi, rapor, sunum, yedek demo videosu | H4 | Final rapor + sunum | Araç yoksa gerçek boyutlu test düzeneği | ⏳ |
| 6 | 14–18 Ara | Teslim, prova (tampon) | – | Teslim | – | ⏳ |

## Alınan kararlar

- 06.11: Kapsam küçültülmeyecek; A4 homografi de plana dahil.
- 09.11: Telefon ve Mac güncellendi; 18 Aralık'a kadar sistem güncellemesi yok.
- 09.11: Uygulama yalnızca iPhone, iOS 27.2+; veri saklama SQLite (Apple SwiftData değil).
- 12.11: Ölçümde parmakla dokunma yerine ekran ortası nişangah + raycast kullanılacak (doğruluk için).
- 12.11: Proje klasörü iCloud'dan çıkarıldı → `~/Developer/arca` (Git güvenliği).
- 12.11: Kutu ölçümü: 3 alt köşe + 1 üst köşe; en/boy yatay uzaklıkla, yükseklik alt köşelerin ortalamasına göre.
- 12.11: Yerleştirme koordinatları: x = genişlik, y = derinlik (0 = arka), z = yükseklik. Puan (z, y, x): alttan-üste, arkadan-öne → yerleştirme sırası = yükleme sırası.
- 12.11: Fiziksel destek kuralı: kutu tabanının en az %70'i bir yüzeye oturmalı.
- 12.11: Python testleri şimdilik standart `unittest` ile (ek kurulum gerektirmez).
- 13.11: Kısıtlar: kırılganın üstüne oturulamaz; üstteki eşya alttakinden ağır olamaz; her eşya ağızdan itilerek yüklenebilmeli (yükleme sırası).
- 13.11: Yerel arama: eşya sırasında swap/insert; amaç (hacim, eşya sayısı); 1 s süre (H2 sınırı 3 s).
- 13.11: CP-SAT yalnızca geometri modeli (gevşetme) → kısıtlı problem için üst sınır. H3 iki sette ölçülür: kolay (her şey sığar) ve sıkışık (doluluk 0,8–1,2).
- 13.11: Arama: benzetimli tavlama; genler = eşya sırası + her eşyanın tercih edilen yönü + puan kuralı (zyx / yzx / top). Servis varsayılanı 1 s.
- 13.11: H2 ✅ (en kötü 1,00 s < 3 s). H3 ✅ (ortalama fark: geo 1,33 puan; kısıtlı/üst sınır 4,13 puan). Sonuçlar experiments/H2 ve H3'te.
- 13.11: Öncelik ("mutlaka bagaja"): amaç (öncelikli hacim, toplam hacim, eşya sayısı) sözlük sıralı. Enes'in geri bildirimi üzerine eklendi.
- 13.11: H6 önerileri: hafif (≤ 5 kg) eşyaya kabin yeri; her sığmayan eşya için "şunu çıkarırsan her şey sığar" seçenekleri (en fazla 3, küçük hacimden büyüğe).
- 13.11: Davlumbazlar araçtan araca farklı: veritabanında en geniş yer + davlumbazlar arası genişlik ayrı tutulacak; demo bagajı gerçekçi ölçülere çekilecek.
- 14.11: Doğallık ölçütü (0–1): (yatıklık + alçaklık)/2; amaçta hacimden sonra gelir (aynı hacimde en doğal plan). Demo bagajı: 100×75×52, davlumbazlar 5 cm.
- 14.11: Arka koltuk sırtlığı bagaja doğru yatık çizilir (Enes fark etti). Not: Gerçekte bagaj derinliği tabanda büyük, üstte küçüktür; modelde bagaj dikdörtgen prizma (sınırlılık). İleride sırtlık eğimi kademeli engel olarak eklenebilir.
- 18.11: Vize (ara rapor) hedefi: çalışan prototip = ölç → servise gönder → 3B plan. Servis Mac'te run_server.sh ile; adres uygulamada Ayarlar'dan girilir. Bagaj seçimi şimdilik 3 hazır bagaj + özel ölçü (H5 veritabanı gelince değişecek).
- 19.11: Ara rapor (Ek-2) teslim edildi.
- 19.11: H5 veritabanı: tek doğru kaynak data/vehicles.csv (22 model, her kayıtta kaynak URL + kaynak türü + erişim tarihi) → `python3 -m arca.vehicles build` → Arca/Arca/vehicles.sqlite (uygulamaya gömülü, salt okunur). Kaynaklar üretici belgeleri (Renault/Dacia teknik sayfa-broşür-basın, Volvo/Polestar kılavuzları); Duster için ikincil site (resmî veri). kofferraum.org otomatik erişime kapalı olduğu için kullanılmadı.
- 19.11: H5 bagaj modeli: W = davlumbazlar arası (en dar) genişlik tüm tabana uygulanır (davlumbaz konumu kaynaklarda yok → güvenli taraf); D = taban uzunluğu; H = kaynaktaki yükseklik ve tanımı (raf altı / bagaj ağzı / üretici load height) ayrıca saklanır. Volvo 'load height' raf yokken ölçü → sınırlılık.
- 19.11: Kendi bagajını ölçme: 5 nokta (sol/sağ davlumbaz iç yüzü, koltuk dibi, taban ucu, raf altı); eşya ölçümüyle aynı AR yöntemi. Sonuç 'Özel bagaj' olarak kaydedilir.
- 19.11: A4 homografi ölçümü: kâğıt yüzün üstüne konur, fotoğrafta kâğıdın 4 köşesi + yüzün 4 köşesi işaretlenir → 4 noktalı normalleştirilmiş DLT ile homografi → yüz kenarları mm. Üst yüz (en × boy) + ön yüz (yükseklik). Kâğıt yönü EXIF odak uzaklığından hesaplanan gerçek en/boy oranıyla bulunur (yalnız görünen kenarlar 60°'de yanıltıyordu — benzetimle bulundu); oran A4'ten %10'dan fazla saparsa uyarı.
- 19.11: A4 benzetimi (experiments/A4): 0–70°, σ = 2–10 px, 30–80 cm yüzler → ortalama hata ≤ 1,9 cm (σ = 5 px'te ≤ 0,7 cm). Gerçek fotoğraf denemesi Enes'te.
- 19.11: Enes'in geri bildirimi (kırılgan kutu laptop çantasının üstünde, mantıksız öneriler) üzerine: (a) 7. kural: yumuşak eşyanın (çanta) üstüne sert eşya konmaz; (b) kırılgan eşya ≥ %90 sert zemine oturmalı; (c) 'ağır alta' kuralına 5 kg tolerans (5 kg çanta 3 kg kolinin üstüne konabilir; 18 kg bavul konamaz); (d) kurallar TERS yönde de denetlenir (çıkıntının altına kaydırılan eşya); (e) doğallık = (yatıklık + ağırlıkla ağırlıklı alçaklık + sağlamlık)/3.
- 19.11: Teşhis: eski demo bagajında (100×75×52, davlumbazlı) 8 örnek eşya kurallar olmadan bile sığmıyor — CP-SAT 'OPTIMAL' ile kanıtlandı. Demo artık veritabanındaki Dacia Duster (8/8 sığar).
- 19.11: Öneriler: önce kabin; sonra TAKAS (kabine konabilecek hafif bir eşyayı bagajdan al); çıkarma yalnızca eşya kabine konamıyorsa. 'Mutlaka bagaja' eşyalar ve sığmayandan 2 kattan büyük eşyalar asla çıkarılmaz.
- 19.11: Gerçekçi sınav seti (arca/scenarios.py, 10 senaryo, gerçek bagajlar) + algoritmadan bağımsız kalite denetimi (arca/quality.py). Sonuç: 10/10 senaryoda CP-SAT üst sınırı kadar eşya, 0 kural ihlali; 22 aracın hepsinde örnek eşyalarla 0 ihlal (experiments/senaryolar/SONUC.md).
