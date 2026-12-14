import csv, statistics
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
plt.rcParams["font.family"] = "Inter"
rows = list(csv.DictReader(open("/mnt/user-data/uploads/Developer--arca/experiments/H2/h2_final_sonuclar.csv", encoding="utf-8")))
sets = [("kolay", "Geniş bagaj (100×90×50 cm)", "#257de0"), ("sikisik", "Küçük bagaj (80×60×45 cm)", "#f47230")]
ns = [5, 10, 15]
fig, ax = plt.subplots(figsize=(6.4, 3.4), dpi=220)
for k, (s, label, col) in enumerate(sets):
    xs, mean, lo, hi = [], [], [], []
    for j, n in enumerate(ns):
        v = [float(r["sure_s"]) for r in rows if r["set"] == s and int(r["n"]) == n]
        m = statistics.mean(v)
        xs.append(j + (k - 0.5) * 0.22); mean.append(m); lo.append(m - min(v)); hi.append(max(v) - m)
    ax.errorbar(xs, mean, yerr=[lo, hi], fmt="o", color=col, ms=6, capsize=4, lw=1.6, label=label,
                markeredgecolor="white", markeredgewidth=1.2)
ax.axhline(3.0, color="#666666", lw=1.2, ls="--")
ax.text(2.42, 3.04, "H2 sınırı: 3 s", ha="right", va="bottom", fontsize=8, color="#444444")
ax.set_xticks(range(3)); ax.set_xticklabels([f"{n} eşya" for n in ns], fontsize=9)
ax.set_ylabel("Plan üretme süresi (s)", fontsize=9); ax.set_ylim(0, 3.4); ax.set_xlim(-0.5, 2.5)
ax.tick_params(labelsize=8.5, length=0)
ax.grid(axis="y", color="#e6e6e6", lw=0.8); ax.set_axisbelow(True)
for sp in ("top", "right", "left"): ax.spines[sp].set_visible(False)
ax.spines["bottom"].set_color("#999999")
ax.legend(fontsize=8, frameon=False, loc="lower right")
plt.tight_layout(); plt.savefig("fig/h2_sure.png", facecolor="white")
