# 3B araç modeli — kaynak ve lisans

- **Model:** Kenney "Car Kit" (sürüm 3.1) içindeki `suv.glb`
- **Kaynak:** https://kenney.nl/assets/car-kit
- **Lisans:** Creative Commons Zero (CC0) — kişisel, eğitim ve ticari kullanım serbest; atıf zorunlu değil.
  Yine de raporda "3B araç modeli: Kenney (kenney.nl), CC0" diye belirtiyoruz.
- **Uygulamadaki dosya:** `Arca/Arca/car_suv.bin` (yaklaşık 125 KB)

## Nasıl hazırlandı
`suv.glb` Python ile (trimesh) okundu ve yalın bir üçgen listesine çevrildi (`ARC1` biçimi):
1. Model 180° çevrildi (arka taraf +z), arkadaki yedek lastik çıkarıldı.
2. Arka cam dikleştirildi: tavanın arka kenarı geriye kaydırıldı, böylece bagaj kapağı dik oldu (Duster gibi).
3. Üçgenler sınıflandırıldı: boya (yeşil → uygulamada bej "Sandstone" tonu), kaplama/far, cam
   (üst gövde; uygulamada yarı saydam), bagaj kapağı (ayrı parça; uygulamada menteşesinden 115° kalkık).
4. Gri-mavi kaplama nötr koyu griye çevrildi; renkler dokudan köşe rengine aktarıldı (doku dosyası gerekmez).

## Uygulamada (CarModel.swift)
Model her araçta bagaj ölçülerine göre esnetilir: kapı eşiği = bagaj tabanı (y = 0), bagaj kapağı düzlemi = bagaj ağzı
(z = D). Eşiğin altı (tekerlek, tampon) gerçekçi yüksekliğe, üstü bagaj yüksekliğine göre ayrı ölçeklenir. Şimdilik
yalnız SUV kasası için model var; diğer kasalarda sade görünüm kalır.
