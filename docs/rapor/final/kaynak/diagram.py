import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch
plt.rcParams["font.family"] = "Inter"

fig, ax = plt.subplots(figsize=(10, 6.2), dpi=200)
ax.set_xlim(0, 100); ax.set_ylim(0, 62); ax.axis("off")

def group(x, y, w, h, title, fc, ec):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.4,rounding_size=2", fc=fc, ec=ec, lw=1.2))
    ax.text(x + 1.2, y + h - 1.8, title, fontsize=9.5, weight="bold", color=ec, va="top")

def box(x, y, w, h, text, fc="white", ec="#555"):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.3,rounding_size=1.5", fc=fc, ec=ec, lw=0.9))
    ax.text(x + w / 2, y + h / 2, text, ha="center", va="center", fontsize=7.6, linespacing=1.3)

def arrow(a, b, text=None, color="#333", ls="-", tx=None, style="-|>"):
    ax.add_patch(FancyArrowPatch(a, b, arrowstyle=style, mutation_scale=11, color=color, lw=1.0, ls=ls))
    if text:
        mx, my = tx if tx else ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        ax.text(mx, my, text, fontsize=7.2, ha="center", va="center", color=color,
                bbox=dict(fc="white", ec="none", pad=1))

group(1, 21, 44, 40, "1. iOS uygulaması (Swift, SwiftUI)", "#eef4fb", "#1b64be")
box(3, 47, 19, 9, "AR ölçüm (ARKit)\n3 alt + 1 üst köşe,\nzemin düzlemi + dikey çizgi", "#dbe9fa")
box(24, 47, 19, 9, "A4 kâğıdıyla fotoğraftan\nölçüm (homografi)\nve elle giriş", "#dbe9fa")
box(3, 36, 19, 9, "Eşya listesi\nağırlık · kırılgan · dik ·\nyumuşak · şekil alır · öncelik")
box(24, 36, 19, 9, "Araç seçimi (29 model,\ngömülü SQLite) · kendi\nbagajını ölçme · topluluk")
box(3, 24, 19, 10, "3B plan (SceneKit)\nadım adım animasyon ·\nalternatif yerleşimler", "#dbe9fa")
box(24, 24, 19, 10, "Yönlendirme: yerini değiştir,\n'bu bagajda olmalı', geri al ·\nsesli yükleme modu")

group(55, 21, 44, 40, "2. Yerleştirme servisi (Python, FastAPI)", "#eef7ee", "#006c10")
box(57, 47, 40, 9, "Paralel portföy (2 s, ayrı çekirdekler):  EMS + tavlama  ·  uç nokta + tavlama\n·  kurallı CP-SAT  ·  GRASP dalışları   →  en iyi plan (sözlük sıralı amaç)", "#d8efd8")
box(57, 36, 19, 9, "8 yükleme kuralı\ndestek · kırılgan · ağır alta ·\nyumuşak · sıra · dik · erişim", "#fff4d6", "#b07800")
box(78, 36, 19, 9, "Öneri motoru\nkabin yeri · takas ·\nçıkarma seçenekleri")
box(57, 24, 19, 10, "Alternatifler ve onarım\nfarklı tohumlar · görünür\nfark ≥ 10 cm · önceki plan")
box(78, 24, 19, 10, "Topluluk araçları\naralık denetimi · onay /\nşikâyet (3 şikâyet gizler)")

group(55, 1, 44, 16, "3. Değerlendirme (yalnızca test)", "#fdf0f0", "#b0302f")
box(57, 3.5, 19, 9, "CP-SAT kesin çözüm\n(yalnız geometri,\nüst sınır)", "#f9dada", "#b0302f")
box(78, 3.5, 19, 9, "H2 süre · H3 optimuma\nuzaklık · bağımsız\nkural denetimi")
group(1, 1, 44, 16, "Kalite ve süreç", "#f4f4f4", "#555")
box(3, 3.5, 19, 9, "128 otomatik test\n(94 Python, 34 iOS)")
box(24, 3.5, 19, 9, "Git/GitHub · haftalık sprint ·\nkarar kaydı ·\nYZ kullanım günlüğü")

arrow((45.4, 51.5), (56.6, 51.5), "eşyalar + bagaj (JSON)", tx=(50.5, 54))
arrow((56.6, 29), (45.4, 29), "plan + öneriler", tx=(50.5, 26.6))
arrow((66.5, 23.5), (66.5, 17.6), ls="--", color="#b0302f"); ax.text(68, 19.6, "karşılaştırma", fontsize=7.2, color="#b0302f", va="center")
arrow((76.2, 8), (77.8, 8))
plt.tight_layout()
plt.savefig("fig/sistem_semasi.png", bbox_inches="tight", facecolor="white")
