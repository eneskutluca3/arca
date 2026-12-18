# Arca

**Arca: Artırılmış Gerçeklik ile Eşya Ölçümü ve 3B Yerleştirme Optimizasyonu Tabanlı Araç Bagajı Yükleme Asistanı**

İstanbul Üniversitesi Fen Fakültesi, Bilgisayar Bilimleri Bölümü · Bitirme Projesi (2026–2027 Güz)
Muhammed Enes Kutluca · Danışman: Prof. Dr. Sevinç Gülseçen

Arca, eşyaları telefon kamerasıyla ölçer, aracın bagajına nasıl yerleştirileceklerini üç boyutlu ve adım adım gösterir. Sığmayan eşyalar için kabin yeri, takas ve çıkarma önerileri sunar.

## Klasör yapısı

| Klasör | İçerik |
|---|---|
| `Arca/` | iOS uygulaması (Swift, SwiftUI, ARKit, SceneKit) ve iOS testleri |
| `server/` | Yerleştirme servisi (Python, FastAPI, OR-Tools) ve Python testleri |
| `data/` | Araç bagajı veritabanı (`vehicles.csv`, her kaydın kaynağıyla) |
| `experiments/` | H1–H5 ve A4 deneylerinin ham verileri, betikleri ve sonuçları |
| `docs/` | Final raporu, sunum ve proje belgeleri |

## Çalıştırma

**1. Yerleştirme servisi (Mac, Python 3.9+)**

```bash
bash server/run_server.sh
```

İlk çalıştırmada sanal ortamı kurar, sonra servisi yerel ağda başlatır.

**2. iOS uygulaması (Xcode, iPhone)**

`Arca/Arca.xcodeproj` dosyasını Xcode ile açın, hedef olarak iPhone'u seçip çalıştırın (⌘R). Telefon ve Mac aynı ağda olmalıdır; servis adresi uygulamanın Ayarlar ekranından değiştirilebilir. AR ölçüm gerçek cihaz gerektirir.

**3. Testler**

```bash
cd server && .venv/bin/pip install -r requirements-dev.txt && .venv/bin/python -m pytest
```

iOS testleri Xcode'da ⌘U ile çalışır.

## Ölçülebilir hedefler ve sonuçlar

| Kod | Hedef | Ölçüt |
|---|---|---|
| H1 | AR ile eşya ölçümü | 20–80 cm eşyalarda ortalama mutlak hata < 3 cm |
| H2 | Hızlı plan | ≤ 15 eşya için plan < 3 s |
| H3 | Plan kalitesi | Kesin çözüme göre hacim farkı < 10 yüzde puan |
| H4 | Gerçek yüklemede yarar | ≥ 5 senaryoda elle yüklemeyle karşılaştırma |
| H5 | Araç veritabanı | ≥ 20 araç modeli; kendi bagajını ölçme |
| H6 | Gösterim ve öneriler | 3B adım adım plan; her sığmayana öneri |

Sonuçların ayrıntısı final raporundadır (`docs/rapor/final/`).
