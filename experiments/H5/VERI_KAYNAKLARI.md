# H5 — Araç bagaj ölçüleri: veri kaynakları (araştırma notu, 12.11.2026)

**Sorun:** Üreticiler bagajı çoğunlukla yalnızca hacim (litre, VDA) olarak verir. Yerleştirme algoritması ise
iç ölçülere ihtiyaç duyar: taban uzunluğu (derinlik), genişlik (tekerlek davlumbazları arası ve üstü), yükseklik
(bagaj rafına / tavana kadar). ADAC de üreticilerden litre yanında uzunluk/genişlik/yükseklik vermelerini istemektedir.

## Bulunan kaynaklar (güvenilirlik sırasıyla)

1. **Üretici kullanım kılavuzları** (en güvenilir, kaynak gösterilebilir)
   - Örn. Volvo ve Polestar kılavuzlarında "Load length, floor", "Load width, floor", "Load height" gibi
     harfli ölçü tabloları var.
   - Dezavantaj: Her marka vermiyor; formatlar farklı.
2. **kofferraum.org** — çok sayıda model için bagaj genişliği / uzunluğu / yüksekliği (cm) ve çizimler.
   - Dezavantaj: Davlumbaz arası genişlik ayrı verilmeyebilir; otomatik erişim robots.txt ile kapalı
     (değerler tarayıcıdan elle okunmalı); ölçüm yöntemi her modelde aynı olmayabilir.
3. **ADAC Autotest PDF'leri** — bagaj kullanılabilirliği metinle anlatılıyor, hacim ölçümleri var;
   iç ölçüler her zaman tablo halinde değil.
4. **Forumlar** (motor-talk vb.) — kullanıcı ölçümleri; kaynak olarak zayıf, yalnızca çapraz kontrol için.

## Önerilen yaklaşım

- 20+ model, Türkiye'de yaygın modellerden seçilir (B, C, SUV, sedan, station karışık).
- Her satırda **kaynak** ve **kaynak türü** sütunu tutulur (kılavuz / kofferraum.org / kendi ölçümümüz).
- Modelleme: ana hacim = uzunluk × genişlik × yükseklik (raf altı). Davlumbaz arası genişlik biliniyorsa
  iki yan **engel kutusu** eklenir; bilinmiyorsa genişlik olarak **en dar ölçü** alınır (güvenli taraf).
- Raporda sınırlılık olarak açıkça yazılır: bagajlar gerçekte dikdörtgen prizma değildir.
- Kullanıcının kendi bagajını ölçmesi (H5'in ikinci yarısı) bu belirsizliği kişisel araç için giderir.

## Sonuç (19.11.2026)

- **22 model** (ölçüt ≥ 20 ✅) — `data/vehicles.csv`; her satırda kaynak bağlantısı, kaynak türü, erişim tarihi ve not.
- Kaynak türleri: üretici kılavuzu (Volvo, Polestar), üretici teknik sayfası / broşürü / basın bülteni (Renault, Dacia), 1 ikincil site (Duster; site değerleri resmî veri olarak sunuyor).
- kofferraum.org: otomatik erişime kapalı olduğu için kullanılmadı.
- Eksik: Türkiye'de yaygın bazı modeller (Megane Sedan, Egea, Captur) için üretici bagaj **yüksekliği** yayımlamıyor → kendi ölçümümüzle eklenecek.
- Doğrulama: `cd server && python3 -m arca.vehicles check` (aralık, tekrar, kaynak kontrolü) ve `tests/test_vehicles.py`.
