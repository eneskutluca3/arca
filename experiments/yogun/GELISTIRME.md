# Yoğun bagaj geliştirmesi (23.11.2026) — ne denendi, ne işe yaradı

## 1. Adil ölçüm
Eski yoğun kıyasta (run_dense.py) eşyaların geometrik olarak sığdığı biliniyordu ama ağırlık / kırılgan / yumuşak
özellikleri rastgele verildiği için **kurallara uyan** bir yerleşimin var olup olmadığı bilinmiyordu. Yeni örnek
üretici (`kurali_ornekler.py`) özellikleri bilinen yerleşime bakarak verir; her örnekte tüm kurallara uyan bir
yerleşim ve onu sağlayan bir yükleme sırası **kesin olarak vardır** (bağımsız kalite denetiminden geçirilir).
Kıyas: 4 bagaj (Clio 4, Sandero 3, Duster 3, XC40) × doluluk %80/%90/%100 × 8/12/16 eşya × 5 örnek = 180 örnek.

## 2. Teşhis
- Hiçbir kural tek başına suçlu değil; kurallar kapatılsa bile en zor grupta (12–16 eşya, %90) örneklerin yarısı çözülemiyordu.
- **Asıl bulgu:** uç nokta sezgiseline eşyalar bilinen DOĞRU sırayla ve DOĞRU yönle verilse bile 32 zor örneğin yalnızca
  16'sında hepsi yerleşti. Yani zayıf halka arama değil, "eşyayı nereye koyayım" adımı (kod çözücü): uç nokta kümesi
  bazı köşeleri hiç üretmiyor.

## 3. Denenenler (32 zor örnek: 12 ve 16 eşya, %90 doluluk; 1 s)

| Deneme | Yalnız geometri | Kurallı | Sonuç |
|---|---|---|---|
| Eski: uç nokta + tavlama | 15–16 | 3 | başlangıç |
| Konum öncelikli best-fit (temas puanı), GRASP | 11 | 2 | tek başına daha kötü |
| **EMS (maksimal boş alanlar) kod çözücü** + tavlama | 12–16 | 5–8 | kurallıda daha iyi, ~3 kat hızlı |
| + kırılgan/yumuşak eşyayı tavana yakın koyma | — | 8 (2 tohum: 12) | küçük ama tutarlı kazanç |
| DFTRC puanı (Gonçalves & Resende) | 12 | 5–6 | yarar yok |
| Sığmayan eşyayı sırada öne alma (yönlü hamle) | 16 | 5 | yarar yok |
| Tavlama sıcaklığı T0 = 0,2 / 0,08 / 0,03 / **0,01** | — | 5 / 5–7 / 8–9 / **9–10** | düşük sıcaklık daha iyi |
| Geri izlemeli ağaç araması (DFS) | 7 | 1–4 | derinde takılıyor, kullanılmadı |
| Rastgele açgözlü dalışlar (temas) | 12 | 1–2 | geometride güçlü, tek başına kurallıda zayıf |
| **Paralel portföy** (EMS-SA, eski, EMS-SA tohum 1, dalış) | 22 | 10 | **her yöntem farklı örnekleri çözüyor** |

## 4. Sonuç (180 örnek, her yöntem 2 s; bkz. KURALLI_2s.md)
Tüm eşyaların kurallara uyarak yerleştiği örnek oranı: **eski %47 → portföy-4 %62**; en büyük kazanç 12 eşyada
(%100 doluluk: %10 → %65; %90: %25 → %55). Kural ihlali: 0. Portföy eski yöntemi de içerdiği için hiçbir örnekte
eskiden kötü olamaz. 16 eşya + %90–100 doluluk hâlâ zor (%5–10): bunlar giyotin kesitli "yapboz" örnekleri;
gerçek kullanımda eşyalar arasında boşluk kalır.

## 5. Uygulamadaki karşılığı
`/pack` artık `portfolio.portfolio_pack` kullanır: 4 yöntem Mac'in 4 çekirdeğinde AYNI ANDA, aynı süre sınırıyla
(2 s) çalışır; en iyi plan seçilir. Toplam süre artmaz (H2 < 3 s korunur). Çekirdek sayısı `ARCA_WORKERS` ile sınırlanabilir.
