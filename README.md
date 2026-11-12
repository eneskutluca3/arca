# Arca

**Arca: Artırılmış Gerçeklik ile Eşya Ölçümü ve 3B Yerleştirme Optimizasyonu Tabanlı Araç Bagajı Yükleme Asistanı**

BİLG7001 Bitirme Projesi · Muhammed Enes Kutluca · Danışman: Prof. Dr. Sevinç Gülseçen

## Klasör yapısı

| Klasör | İçerik |
|---|---|
| `Arca/` | iOS uygulaması (Swift, SwiftUI, ARKit) |
| `server/` | Yerleştirme servisi (Python, FastAPI, OR-Tools) — yakında |
| `experiments/` | H1–H6 test verileri ve sonuç tabloları |
| `docs/` | Plan, YZ kullanım günlüğü, rapor taslağı |

## Ölçülebilir hedefler

- **H1:** 20–80 cm eşyalarda AR ölçümü, ortalama hata < ±3 cm
- **H2:** ≤15 eşya için plan < 3 sn
- **H3:** Küçük örneklerde CP-SAT en iyi çözüme göre hacim farkı < %10
- **H4:** ≥5 senaryoda plan ile manuel yerleştirme karşılaştırması
- **H5:** ≥20 araç modelli bagaj veritabanı + kullanıcının kendi bagajını ölçmesi
- **H6:** 3B adım adım plan, sığmayan eşyalar için öneri
