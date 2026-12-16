# H4 — Arca'nın hesapladığı planlar (algoritma çıktısı, ölçüm değil)

Servisteki algoritma (portfolio_pack, 1 s + 0,5 s iyileştirme) H4 düzeneğiyle (100 × 66,5 × 70,6 cm) ve eşyaların
şerit metre ölçüleriyle çalıştırıldı (17.12.2026). Ağırlıklar tahmini (bavullar 7/12/20 kg); S5'te koli ve küçük kutu
kırılgan, sırt çantası her senaryoda yumuşak. Bu tablo planın öngördüğünü verir; düzenekteki fiziksel sonuçlar
(deneme sayısı, süre, uygulanabilirlik) h4_sonuclar.csv'ye ayrıca girilir.

| Senaryo | Eşya | Planda sığan | Sığmayan | Planın hacim doluluğu | Hesaplama süresi | Kural ihlali (denetim) |
|---|---|---|---|---|---|---|
| S1 | 7 | 7 | — | %71 | 0,52 s | 0 |
| S2 | 8 | 8 | — | %81 | 0,57 s | 0 |
| S3 | 7 | 6 | Koli | %79 | 1,00 s | 0 |
| S4 | 9 | 8 | Koli | %84 | 1,00 s | 0 |
| S5 | 9 | 7 | Koli, Büyük bavul | %59 | 1,00 s | 0 |

Dizilimler ve yükleme sırası: arca_planlari.png; ayrıntılı konumlar: planlar.json.
