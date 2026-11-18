# Enes'in yapacakları (bekleyen işler)

Bu dosya, telefon / Mac / fiziksel ölçüm gerektirdiği için yalnızca Enes'in yapabileceği işleri tutar.
Biten işler [x] ile işaretlenir. Sıra önemlidir: üstteki işler önce.
Kural: Hiçbir madde atlanmaz; ertelenen iş bu listede kalır ve haftalık özette hatırlatılır.

## Öncelikli (kod doğrulaması — kısa)
- [x] **Xcode'da derleme + testler:** (12.11: 10 test geçti) Developer → arca → Arca → Arca.xcodeproj aç; cihaz: iPhone 18 Pro simülatörü; **Cmd + U** → 10 test yeşil mi? (Kırmızı varsa ekran görüntüsü)
- [ ] **Simülatörde deneme:** ▶ → + → Elle ekle → bir eşya ekle → listede görünüyor mu?
- [ ] **Öncelik + öneri denemesi (simülatör):** Elle eşya eklerken "Mutlaka bagaja" anahtarı görünüyor mu? 3B plan ekranında "Kırılgan kutu bagaja sığmadı" kartı ve öneriler görünüyor mu?
- [ ] **YENİ 3B ekran denemesi (simülatör, öncelikli):** ▶ → "3B yerleştirme planı (demo)" → ▶ (oynat) düğmesi: eşyalar bagaj ağzından kayarak giriyor mu? Bavul/koli/çanta farklı görünüyor mu? Derleme hatası varsa ekran görüntüsü.
- [ ] **3B plan denemesi (simülatör):** Ana ekranda "3B yerleştirme planı (demo)" → kutular görünüyor mu, ileri/geri oklar çalışıyor mu, parmakla çevirince sahne dönüyor mu? (ekran görüntüsü)
- [ ] **GitHub:** GitHub Desktop → Push origin (her gün bir kez yeterli; son: 12.11 ✅)
- [ ] Eski klasörü çöpe at: Dokumente → GitHub → arca

## Telefonla (iPhone 13)
- [ ] **Kutu ölçümü denemesi:** + → Kamerayla ölç → 3 alt köşe + 1 üst köşe → şerit metre değerleriyle karşılaştır (en / boy / yükseklik)
- [ ] **Kamerayla ölç → Bu ölçüyü kullan → form** akışı çalışıyor mu?

## H1 ölçüm deneyi (yaklaşık 1–1,5 saat)
- [ ] En uzun kenarı 20–80 cm olan **10 eşya** topla (kutu, bavul, sırt çantası, ayakkabı kutusu, kargo kutusu…)
- [ ] Her eşyanın en / boy / yüksekliğini **şerit metreyle** ölç
- [ ] Her eşyayı uygulamada **3 kez** ölç (aynı adla kaydet: ör. "Kutu1"); formdaki "H1 testi · şerit metre ölçüsü" alanlarını doldur
- [ ] Işık ve yüzey koşulunu not et (iyi/orta ışık, desenli/düz zemin)
- [ ] Sol üst **H1 verisi** → CSV'yi kendine gönder (AirDrop / Mail) → bana ver

## Vize demosu: telefon ↔ Mac bağlantısı (yaklaşık 15 dk) — ÖNCELİKLİ
- [ ] Xcode'da **Cmd + U** (iPhone 18 Pro simülatörü): yeni testler dahil hepsi yeşil mi?
- [ ] Mac'te **Terminal** → `bash ~/Developer/arca/server/run_server.sh` → ekrana yazan adresi not et (ilk sefer 1–2 dk kurulum)
- [ ] iPhone'u kabloyla bağla, Xcode'da **iPhone von Enes** seç, **▶**
- [ ] Uygulamada sağ üst **⚙︎** → Sunucu adresi → adresi yaz → **Bağlantıyı test et** (✅?). iPhone "yerel ağ" izni sorarsa **İzin ver**
- [ ] Birkaç eşya ekle (elle ya da kamerayla) → **Yerleştirme planı oluştur** → 3B plan açılıyor mu? (ekran görüntüsü)

## Sonraki haftalar (zamanı gelince hatırlatılacak)
- [ ] H4 için: araç erişimi var mı, yoksa test düzeneği mi? (karar)
- [ ] H4: 5 senaryo testi (manuel yerleştirme vs plan)
- [ ] H5: kendi bagajını ölçme özelliğini denemek (bir araçta ya da düzenekte)
- [ ] A4 homografi ölçümünü denemek
- [ ] Danışmana ara durum göstermek (isteğe bağlı)
