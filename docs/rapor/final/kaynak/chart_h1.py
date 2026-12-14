import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
plt.rcParams["font.family"] = "Inter"
d = pd.read_csv("/mnt/user-data/uploads/Developer--arca/experiments/H1/h1_olcumler.csv")
d["err"] = (d.olcum_cm - d.gercek_cm).abs()
ar = d[d.esya_id.str.match(r"E\d+") & ~d["not"].fillna("").str.contains("a4_fotograf")]
g = ar.groupby(["esya_id", "esya_adi"]).agg(ort=("err", "mean"), mx=("err", "max")).reset_index()
kisa = {"Yassı kutu (53x22x6)": "Yassı kutu", "Yassı kutu 2 (50x31x7)": "Yassı kutu 2",
        "Küçük kutu (35x20x12)": "Küçük kutu", "Küçük kargo kutusu": "Kargo kutusu"}
g["ad"] = g.esya_adi.map(lambda s: kisa.get(s, s))
g = g.sort_values("ort")
fig, ax = plt.subplots(figsize=(6.4, 3.6), dpi=220)
y = range(len(g))
cols = ["#9aa5b8" if e == "E07" else "#257de0" for e in g.esya_id]
ax.barh(list(y), g.ort, color=cols, height=0.62)
ax.scatter(g.mx, list(y), marker="|", s=90, color="#1b2a4a", lw=1.6, zorder=3, label="En büyük hata")
ax.axvline(3.0, color="#666666", lw=1.2, ls="--")
ax.text(2.97, len(g) - 0.4, "H1 sınırı: 3 cm", ha="right", va="center", fontsize=8, color="#444444")
for yi, (o, e) in zip(y, zip(g.ort, g.esya_id)):
    ax.text(o + 0.05, yi, f"{o:.2f}".replace(".", ","), va="center", fontsize=7.5, color="#1b2a4a")
ax.set_yticks(list(y)); ax.set_yticklabels([a + (" *" if e == "E07" else "") for a, e in zip(g.ad, g.esya_id)], fontsize=8.5)
ax.set_xlabel("Mutlak hata (cm) - çubuk: ortalama, çizgi: en büyük", fontsize=8.5)
ax.set_xlim(0, 3.5); ax.tick_params(labelsize=8.5, length=0)
from matplotlib.ticker import FuncFormatter
ax.xaxis.set_major_formatter(FuncFormatter(lambda v, _: f"{v:.1f}".replace(".", ",")))
ax.grid(axis="x", color="#e6e6e6", lw=0.8); ax.set_axisbelow(True)
for sp in ("top", "right", "left"): ax.spines[sp].set_visible(False)
ax.spines["bottom"].set_color("#999999")
plt.tight_layout(); plt.savefig("fig/h1_hata.png", facecolor="white")
