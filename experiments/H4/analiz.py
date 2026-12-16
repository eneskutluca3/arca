"""H4: planla yükleme ile elle yüklemenin karşılaştırması (SONUC.md).

Veri: h4_sonuclar.csv (her senaryo için iki satır: elle ve plan).
Ölçüt (öneri formu H4): en az 4 senaryoda plan, elle yüklemeden daha az ya da eşit denemeyle en az o kadar eşya
sığdırır ve hiç kural ihlali olmaz.
"""
import csv
from pathlib import Path

yol = Path(__file__).with_name("h4_sonuclar.csv")
rows = [r for r in csv.DictReader(open(yol, encoding="utf-8")) if r["sigan"]]
by = {}
for r in rows:
    by.setdefault(r["senaryo"], {})[r["yontem"]] = r

sat = ["# H4 sonuçları", "", "| Senaryo | Hedef doluluk | Elle: sığan | Elle: deneme | Elle: başarı | Elle: süre (dk) | Elle: ihlal | Plan: sığan | Plan: deneme | Plan: başarı | Plan: süre (dk) | Plan: ihlal | Plan uygulandı | Ölçüt |",
       "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
basarili = toplam = 0
for s in sorted(by):
    e, p = by[s].get("elle"), by[s].get("plan")
    if not (e and p):
        continue
    toplam += 1
    ok = (int(p["sigan"]) >= int(e["sigan"]) and int(p["deneme"]) <= int(e["deneme"])
          and int(p["ihlal"] or 0) == 0)
    basarili += ok
    t = e["toplam_esya"] or p["toplam_esya"]
    sat.append(f"| {s} | %{float(e['hedef_doluluk']) * 100:.0f} | {e['sigan']}/{t} | {e['deneme']} | {e['basari']} | {e['sure_dk']} | {e['ihlal'] or 0} | "
               f"{p['sigan']}/{t} | {p['deneme']} | {p['basari']} | {p['sure_dk']} | {p['ihlal'] or 0} | {p['plan_uygulandi']} | {'✓' if ok else '✗'} |")
if toplam:
    sat += ["", f"Ölçütü sağlayan senaryo: {basarili}/{toplam} → H4 {'sağlandı' if basarili >= 4 else 'sağlanmadı'} (en az 4 gerekli)."]
else:
    sat += ["", "Henüz veri yok."]
Path(__file__).with_name("SONUC.md").write_text("\n".join(sat) + "\n", encoding="utf-8")
print("\n".join(sat))
