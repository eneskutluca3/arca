"""H1 ve A4 sonuçları: uygulamanın dışa aktardığı CSV'den hata tablosu (SONUC.md).

Kullanım (proje kökünde):  python3 experiments/H1/analiz.py experiments/H1/<uygulamadan gelen>.csv
- 'not' sütunu a4_fotograf olan satırlar A4 yöntemidir, diğerleri AR (kamera).
- En ve boy, kullanıcının şerit metreyle hangisine "en" dediğine bağlı olmasın diye eşleştirilerek
  karşılaştırılır (küçük ↔ küçük, büyük ↔ büyük); yükseklik ayrı.
- Gerçek değeri boş satırlar ve P ile başlayan pilot satırları hesaba katılmaz.
"""
import csv
import statistics as st
import sys
from collections import defaultdict
from pathlib import Path


def oku(yol):
    olc = defaultdict(dict)            # (yöntem, eşya, ölçüm_no) -> {boyut: (gerçek, ölçülen)}
    with open(yol, encoding="utf-8") as f:
        for r in csv.DictReader(f):
            if r["esya_id"].startswith("P") or not r["gercek_cm"]:
                continue
            y = "A4" if r.get("not", "") == "a4_fotograf" else "AR"
            olc[(y, r["esya_adi"], r["olcum_no"])][r["boyut"]] = (float(r["gercek_cm"]), float(r["olcum_cm"]))
    return olc


def hatalar(olc):
    out = defaultdict(list)            # yöntem -> [(eşya, boyut, hata)]
    for (y, ad, _), d in olc.items():
        if not {"en", "boy", "yukseklik"} <= d.keys():
            continue
        g = sorted([d["en"][0], d["boy"][0]])
        o = sorted([d["en"][1], d["boy"][1]])
        out[y] += [(ad, "kısa kenar", o[0] - g[0]), (ad, "uzun kenar", o[1] - g[1]),
                   (ad, "yükseklik", d["yukseklik"][1] - d["yukseklik"][0])]
    return out


def ozet(h):
    a = [abs(x) for _, _, x in h]
    return len(h), st.mean(a), (st.pstdev([x for *_, x in h]) if len(h) > 1 else 0), max(a)


def main():
    yollar = sys.argv[1:] or [str(Path(__file__).with_name("h1_olcumler.csv"))]
    olc = {}
    for y in yollar:
        olc.update(oku(y))
    hs = hatalar(olc)
    satir = ["# H1 / A4 sonuçları", "", f"Veri: {', '.join(Path(y).name for y in yollar)}", "",
             "| Yöntem | Ölçüm sayısı | Ortalama mutlak hata (cm) | Std. sapma (cm) | En büyük hata (cm) | H1 hedefi (< 3 cm) |",
             "| --- | --- | --- | --- | --- | --- |"]
    for y in ("AR", "A4"):
        if hs.get(y):
            n, mae, sd, mx = ozet(hs[y])
            satir.append(f"| {y} | {n} | {mae:.2f} | {sd:.2f} | {mx:.2f} | {'sağlandı' if mae < 3 else 'sağlanmadı'} |")
    for y in ("AR", "A4"):
        if not hs.get(y):
            continue
        satir += ["", f"## {y}: boyuta göre", "", "| Boyut | Ölçüm | Ortalama mutlak hata (cm) |", "| --- | --- | --- |"]
        for b in ("kısa kenar", "uzun kenar", "yükseklik"):
            v = [abs(x) for _, bb, x in hs[y] if bb == b]
            if v:
                satir.append(f"| {b} | {len(v)} | {st.mean(v):.2f} |")
        satir += ["", f"## {y}: eşyaya göre", "", "| Eşya | Ölçüm | Ortalama mutlak hata (cm) |", "| --- | --- | --- |"]
        for ad in sorted({a for a, *_ in hs[y]}):
            v = [abs(x) for a, _, x in hs[y] if a == ad]
            satir.append(f"| {ad} | {len(v)} | {st.mean(v):.2f} |")
    Path(__file__).with_name("SONUC.md").write_text("\n".join(satir) + "\n", encoding="utf-8")
    print("\n".join(satir))


if __name__ == "__main__":
    main()
