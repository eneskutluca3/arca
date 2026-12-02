# Enes'in yapacakları (bekleyen işler)

Bu dosya, telefon / Mac / fiziksel ölçüm gerektirdiği için yalnızca Enes'in yapabileceği işleri tutar.
Biten işler [x] ile işaretlenir. Sıra önemlidir: üstteki işler önce.
Kural: Hiçbir madde atlanmaz; ertelenen iş bu listede kalır ve haftalık özette hatırlatılır.

## Öncelikli (kod doğrulaması — kısa)
- [ ] **Çok dolu örnek (30.11):** Servisi kapatıp yeniden başlat → Xcode Cmd + R → + → Tüm eşyaları sil → Örnek eşyaları ekle (artık 10 eşya, Duster'ın %86'sı) → plan: 10'u da sığmalı, spor çantası "bastırarak". Ayrıca kendi zor yükünü dene (eşya ekleyip) ve sonucu söyle.
- [ ] **Yeni animasyon + algoritma (23.11):** Servisi kapatıp yeniden başlat (Arca Servisi Başlat.command) → Xcode **Cmd + R** (derleme hatası varsa ekran görüntüsü) → "3B yerleştirme planı (demo)" → ▶: hayalet hedef, kaldırma–taşıma–bırakma, geri adımda çıkış, hız düğmesi (1×), kaydırıcı. Beğenmediğin anı söyle (ne fazla/az, hızlı/yavaş).
- [ ] **Yeni algoritma denemesi (19.11):** Mac'te servisi kapatıp yeniden başlat (Arca Servisi Başlat.command) → Xcode Cmd + U → ▶ → + → Tüm eşyaları sil → Örnek eşyaları ekle (yumuşak/kırılgan bilgileri yenilendi) → ⚙︎ → Araç veritabanından seç → Dacia Duster → plan. Beğenmediğin her şeyin ekran görüntüsünü at.
- [x] **H5 kodu (19.11):** (19.11: derleme düzeldi, testler geçti) Xcode'da **Cmd + U** → 20 iOS testi yeşil mi? (eski 9 hata da kaybolmalı). Sonra ▶ → ⚙︎ → "Araç veritabanından seç" → bir araç seç → plan o bagajla çıkıyor mu?
- [x] **Xcode'da derleme + testler:** (12.11: 10 test geçti) Developer → arca → Arca → Arca.xcodeproj aç; cihaz: iPhone 18 Pro simülatörü; **Cmd + U** → 10 test yeşil mi? (Kırmızı varsa ekran görüntüsü)
- [ ] **Simülatörde deneme:** ▶ → + → Elle ekle → bir eşya ekle → listede görünüyor mu?
- [x] **Öncelik + öneri denemesi (simülatör):** (19.11: öneri kartı çalışıyor; öncelik anahtarı formda var) Elle eşya eklerken "Mutlaka bagaja" anahtarı görünüyor mu? 3B plan ekranında "Kırılgan kutu bagaja sığmadı" kartı ve öneriler görünüyor mu?
- [x] **YENİ 3B ekran denemesi (simülatör):** (19.11: animasyon çalışıyor) ▶ → "3B yerleştirme planı (demo)" → ▶ (oynat) düğmesi: eşyalar bagaj ağzından kayarak giriyor mu? Bavul/koli/çanta farklı görünüyor mu? Derleme hatası varsa ekran görüntüsü.
- [ ] **3B plan denemesi (simülatör):** Ana ekranda "3B yerleştirme planı (demo)" → kutular görünüyor mu, ileri/geri oklar çalışıyor mu, parmakla çevirince sahne dönüyor mu? (ekran görüntüsü)
- [ ] **GitHub:** GitHub Desktop → Push origin (her gün bir kez yeterli; son: 12.11 ✅)
- [ ] Eski klasörü çöpe at: Dokumente → GitHub → arca

## Telefonla (iPhone 13)
- [ ] **Kutu ölçümü denemesi:** + → Kamerayla ölç → 3 alt köşe + 1 üst köşe → şerit metre değerleriyle karşılaştır (en / boy / yükseklik)
- [ ] **Kamerayla ölç → Bu ölçüyü kullan → form** akışı çalışıyor mu?

## Deney takvimi (ayrıntılı adımlar: "Arca - Deney Kılavuzu" belgesi)
- [ ] **4-5 Aralık · H1** (1-1,5 saat): 10 eşya × 3 kamera ölçümü + şerit metre → ⋯ → "Ölçüm verisini paylaş (H1)" → CSV'yi experiments/H1'e koy
- [ ] **5 Aralık · A4** (30 dk): en az 3 kutu, fotoğraftan ölçüm (veri H1 CSV'sine eklenir)
- [ ] **6-9 Aralık · H4** (yaklaşık 3 saat): yerde Duster düzeneği (100 × 66,5 × 70,6 cm), 5 senaryo × elle/plan → experiments/H4/h4_sonuclar.csv + fotoğraflar (foto/)
- [ ] **Araç bulursan · H5** (30 dk): bagajı kamerayla ve şerit metreyle ölç, değerleri bana ver

## H1 ölçüm deneyi (yaklaşık 1–1,5 saat)
- [ ] En uzun kenarı 20–80 cm olan **10 eşya** topla (kutu, bavul, sırt çantası, ayakkabı kutusu, kargo kutusu…)
- [ ] Her eşyanın en / boy / yüksekliğini **şerit metreyle** ölç
- [ ] Her eşyayı uygulamada **3 kez** ölç (aynı adla kaydet: ör. "Kutu1"); formdaki "H1 testi · şerit metre ölçüsü" alanlarını doldur
- [ ] Işık ve yüzey koşulunu not et (iyi/orta ışık, desenli/düz zemin)
- [ ] Sol üst **H1 verisi** → CSV'yi kendine gönder (AirDrop / Mail) → bana ver

## Vize demosu: telefon ↔ Mac bağlantısı (yaklaşık 15 dk) — ÖNCELİKLİ
- [x] Xcode'da testler (19.11: 14 test geçti)
- [x] Mac'te servis kuruldu ve çalışıyor (19.11). Başlatmak için: ~/Developer/arca → **Arca Servisi Başlat.command** çift tık
- [ ] iPhone'u kabloyla bağla, Xcode'da **iPhone von Enes** seç, **▶**
- [ ] Uygulamada sağ üst **⚙︎** → Sunucu adresi → adresi yaz → **Bağlantıyı test et** (✅?). iPhone "yerel ağ" izni sorarsa **İzin ver**
- [x] Simülatörde uçtan uca deneme (19.11): örnek 8 eşya → plan: 7 yerleşti, %69, cam vazo sığmadı + öneriler; hesaplama 1,00 s, toplam 2,38 s
- [ ] Aynı denemeyi **gerçek iPhone**'da (kablo bulununca): ⚙︎ adresi `http://MacBook-Air-von-Enes.local:8000`

## Sonraki haftalar (zamanı gelince hatırlatılacak)
- [ ] H4 için: araç erişimi var mı, yoksa test düzeneği mi? (karar)
- [ ] H4: 5 senaryo testi (manuel yerleştirme vs plan)
- [ ] H5: kendi bagajını ölçme özelliğini denemek (⚙︎ → "Kendi bagajımı kamerayla ölç", bir araçta ya da düzenekte; şerit metreyle karşılaştır)
- [ ] H5: Yüksekliği tahmini olan modeller (Megane 4 Sedan, Kadjar, Qashqai, Sandero 2, Logan 2) ya da hiç olmayanlar (Fiat Egea, Corolla…): erişebildiğin bir araçta ölçüp bana ver → veritabanına "kendi_olcum" olarak eklerim
- [ ] **A4 ile ölçüm denemesi:** + → "Fotoğraftan ölç (A4 kâğıdı)" → kâğıdı kutunun üstüne koy, fotoğraf çek → kâğıdın 4 köşesi → kutu yüzünün 4 köşesi → İleri → kâğıdı ön yüze daya → aynı → Bitti. En az 3 kutu, şerit metreyle karşılaştır (formdaki "gerçek" alanlarına yaz → H1 verisiyle birlikte dışa aktarılır)
- [ ] Danışmana ara durum göstermek (isteğe bağlı)
