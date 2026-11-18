import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch

fig, ax = plt.subplots(figsize=(10, 5.2), dpi=200)
ax.set_xlim(0, 100); ax.set_ylim(0, 56); ax.axis("off")

def group(x, y, w, h, title, fc, ec):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.4,rounding_size=2", fc=fc, ec=ec, lw=1.2))
    ax.text(x + 1.2, y + h - 2.2, title, fontsize=10, weight="bold", color=ec, va="top")

def box(x, y, w, h, text, fc="white", ec="#555"):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.3,rounding_size=1.5", fc=fc, ec=ec, lw=1))
    ax.text(x + w / 2, y + h / 2, text, ha="center", va="center", fontsize=8.2, linespacing=1.35)

def arrow(a, b, text=None, style="-|>", color="#333", ls="-", rad=0.0, tx=None):
    ax.add_patch(FancyArrowPatch(a, b, arrowstyle=style, mutation_scale=12, color=color, lw=1.1, ls=ls,
                                 connectionstyle=f"arc3,rad={rad}"))
    if text:
        mx, my = tx if tx else ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        ax.text(mx, my, text, fontsize=7.6, ha="center", va="center", color=color,
                bbox=dict(fc="white", ec="none", pad=1))

# iOS
group(1, 26, 44, 28, "1. iOS uygulaması (Swift, SwiftUI)", "#eef4fb", "#2b6cb0")
box(3, 38, 18, 9, "AR ölçüm (ARKit)\n3 alt + 1 üst köşe\n→ en · boy · yükseklik", "#dbe9fa")
box(24, 38, 19, 9, "Eşya listesi\nelle giriş (yedek)\nağırlık · kırılgan · dik ·\nöncelik")
box(3, 28, 18, 8, "Bagaj seçimi\nhazır bagaj / özel ölçü\n(H5: SQLite DB)")
box(24, 28, 19, 8, "3B plan (SceneKit)\nadım adım animasyon\nsığmayanlar + öneriler")

# Servis
group(55, 26, 44, 28, "2. Yerleştirme servisi (Python, FastAPI)", "#eef7ee", "#2f855a")
box(57, 38, 19, 9, "Uç nokta sezgiseli\n(Crainic vd., 2008)", "#d8efd8")
box(78, 38, 19, 9, "Benzetimli tavlama\nsıra · yön · puan kuralı\n+ doğallık ölçütü", "#d8efd8")
box(57, 28, 19, 8, "Kısıtlar: destek %70 ·\nkırılgan üste · ağır alta ·\nyükleme sırası · dik · engel", "#fff8dc", "#b7791f")
box(78, 28, 19, 8, "Öneri motoru (H6)\nkabin yeri ·\nçıkarma seçenekleri")

# Test
group(55, 2, 44, 19, "3. Değerlendirme (yalnızca test)", "#fdf0f0", "#c53030")
box(57, 5, 19, 10, "OR-Tools CP-SAT\nkesin çözüm\n(küçük örnekler)", "#f9dada", "#c53030")
box(78, 5, 19, 10, "H2: süre\nH3: kesin çözüme\nuzaklık")
group(1, 2, 44, 19, "Otomatik testler ve kayıt", "#f4f4f4", "#555")
box(3, 5, 19, 10, "47 birim testi\n(33 Python, 14 iOS)")
box(24, 5, 19, 10, "Git/GitHub (haftalık sprint)\nYZ kullanım günlüğü")

arrow((45.4, 43), (56.6, 43), "eşyalar + bagaj (JSON)", tx=(50.5, 45.5))
arrow((56.6, 31), (45.4, 31), "plan + öneriler", tx=(50.5, 28.6))
arrow((76.2, 42.5), (77.8, 42.5))
arrow((66.5, 37.6), (66.5, 36.2), style="-")
arrow((66.5, 25.4), (66.5, 21.8), ls="--", color="#c53030"); ax.text(68, 23.6, "karşılaştırma", fontsize=7.6, color="#c53030", va="center")
arrow((76.2, 10), (77.8, 10))
plt.tight_layout()
plt.savefig("sistem_semasi.png", bbox_inches="tight", facecolor="white")
