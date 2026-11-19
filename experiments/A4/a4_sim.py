"""A4 referanslı fotoğrafla ölçüm — hata benzetimi (Monte Carlo).

Soru: Kullanıcı köşeleri parmakla birkaç piksel hatayla işaretlerse, çekim açısı ve ölçülen
yüzün büyüklüğü ölçüm hatasını nasıl etkiler?

Model:
  - iPhone 13 ana kamerası benzeri iğne deliği kamera: 4032 × 3024 piksel, yatay görüş açısı ≈ 69°.
  - Yüz ve A4 kâğıdı aynı düzlemde (kâğıt yüzün ortasında). Kamera yüzün merkezine bakar,
    düzlemin normaline göre `aci` derece eğik, uzaklık yüzün fotoğrafın ~%70'ini kaplayacağı kadar.
  - Her işaretlenen köşeye N(0, σ) piksel gürültü eklenir (σ = parmakla işaretleme hassasiyeti;
    büyüteçli sürükleme ile 2–8 piksel tipik varsayım).
  - Homografi uygulamadakiyle AYNI yöntemle (normalleştirilmiş 4 noktalı DLT) hesaplanır.
  - Kâğıdın yönü (dik/yatay) fotoğrafın EXIF odak uzaklığıyla hesaplanan gerçek en/boy oranından bulunur
    (yalnızca görünen kenar uzunluklarına bakmak 60°'de yönü yanlış tahmin ettiriyordu).

Çalıştırma:  python3 experiments/A4/a4_sim.py   →  experiments/A4/a4_sonuclar.csv + SONUC.md
"""
from __future__ import annotations

import csv
import math
from pathlib import Path

import numpy as np

A4 = (210.0, 297.0)  # mm
IMG_W, IMG_H = 4032, 3024
HFOV_DEG = 69.0
FX = (IMG_W / 2) / math.tan(math.radians(HFOV_DEG / 2))
K = np.array([[FX, 0, IMG_W / 2], [0, FX, IMG_H / 2], [0, 0, 1]])


# ---------- uygulamadaki Swift kodunun birebir karşılığı ----------

def estimate(src: np.ndarray, dst: np.ndarray) -> np.ndarray | None:
    """4 nokta eşlemesinden H (src → dst): Hartley normalleştirmesi + kısmi pivotlu Gauss–Jordan."""
    c = src.mean(axis=0)
    mean_dist = np.linalg.norm(src - c, axis=1).mean()
    if mean_dist < 1e-9:
        return None
    s = math.sqrt(2) / mean_dist
    srcn = (src - c) * s
    T = np.array([[s, 0, -s * c[0]], [0, s, -s * c[1]], [0, 0, 1]])
    A = []
    for (x, y), (u, v) in zip(srcn, dst):
        A.append([x, y, 1, 0, 0, 0, -u * x, -u * y, u])
        A.append([0, 0, 0, x, y, 1, -v * x, -v * y, v])
    A = np.array(A, dtype=float)
    for col in range(8):
        p = col + int(np.argmax(np.abs(A[col:, col])))
        if abs(A[p, col]) < 1e-12:
            return None
        A[[col, p]] = A[[p, col]]
        A[col, col:] /= A[col, col]
        for r in range(8):
            if r != col and A[r, col] != 0:
                A[r, col:] -= A[r, col] * A[col, col:]
    Hn = np.append(A[:, 8], 1.0).reshape(3, 3)
    H = Hn @ T
    return H / H[2, 2]


def apply(H: np.ndarray, p: np.ndarray) -> np.ndarray:
    v = H @ np.array([p[0], p[1], 1.0])
    return v[:2] / v[2]


def ordered(pts: np.ndarray) -> np.ndarray:
    c = pts.mean(axis=0)
    ang = np.arctan2(pts[:, 1] - c[1], pts[:, 0] - c[0])
    s = pts[np.argsort(ang)]
    i = int(np.argmin(s[:, 0] + s[:, 1]))
    return np.roll(s, -i, axis=0)


def paper_aspect(corners: np.ndarray, fpx: float, c: tuple[float, float]) -> float | None:
    """Kâğıdın GERÇEK (yatay kenar / dikey kenar) oranı — kamera odak uzaklığı bilinince hesaplanabilir.
    Birim kare → görüntü homografisi H = K·[s1·r1  s2·r2  t] olduğundan |K⁻¹h1| / |K⁻¹h2| = s1 / s2."""
    q = ordered(corners)
    H = estimate(np.array([[0, 0], [1, 0], [1, 1], [0, 1]], dtype=float), q)
    if H is None:
        return None
    Ki = np.linalg.inv(np.array([[fpx, 0, c[0]], [0, fpx, c[1]], [0, 0, 1]]))
    return float(np.linalg.norm(Ki @ H[:, 0]) / np.linalg.norm(Ki @ H[:, 1]))


def paper_h(corners: np.ndarray, flip: bool = False, fpx: float | None = None,
            c: tuple[float, float] | None = None) -> np.ndarray | None:
    q = ordered(corners)
    if fpx is not None and c is not None:
        asp = paper_aspect(corners, fpx, c)
        landscape = (asp is not None and asp > 1) != flip      # odak uzaklığıyla: yön kesin
    else:                                                       # yedek: görünen kenar uzunlukları
        horiz = np.linalg.norm(q[1] - q[0]) + np.linalg.norm(q[2] - q[3])
        vert = np.linalg.norm(q[2] - q[1]) + np.linalg.norm(q[3] - q[0])
        landscape = (horiz >= vert) != flip
    w, h = (A4[1], A4[0]) if landscape else A4
    return estimate(q, np.array([[0, 0], [w, 0], [w, h], [0, h]], dtype=float))


def face_sides(H: np.ndarray, corners: np.ndarray) -> tuple[float, float]:
    q = ordered(corners)
    m = np.array([apply(H, p) for p in q])
    a = (np.linalg.norm(m[1] - m[0]) + np.linalg.norm(m[2] - m[3])) / 2 / 10
    b = (np.linalg.norm(m[2] - m[1]) + np.linalg.norm(m[3] - m[0])) / 2 / 10
    return a, b


# ---------- benzetim ----------

def camera_projection(face_w: float, face_h: float, angle_deg: float) -> np.ndarray:
    """Düzlem (mm, z=0, yüz merkezi orijinde) → görüntü (piksel) için 3×3 homografi K·[r1 r2 t]."""
    a = math.radians(angle_deg)
    # yüzün görüntünün ~%70'ini kaplayacağı uzaklık (yatay yönde)
    dist = (max(face_w, face_h) / 2) / (0.7 * math.tan(math.radians(HFOV_DEG / 2)))
    # kamera düzlem normaline göre x ekseni etrafında `a` kadar dönmüş, yüz merkezine bakıyor
    R = np.array([[1, 0, 0],
                  [0, math.cos(a), -math.sin(a)],
                  [0, math.sin(a), math.cos(a)]])
    t = np.array([0, 0, dist])
    P = K @ np.column_stack([R[:, 0], R[:, 1], t])
    return P / P[2, 2]


def trial(rng, face_w, face_h, angle, sigma):
    P = camera_projection(face_w, face_h, angle)
    paper = np.array([[-A4[0] / 2, -A4[1] / 2], [A4[0] / 2, -A4[1] / 2],
                      [A4[0] / 2, A4[1] / 2], [-A4[0] / 2, A4[1] / 2]])
    face = np.array([[-face_w / 2, -face_h / 2], [face_w / 2, -face_h / 2],
                     [face_w / 2, face_h / 2], [-face_w / 2, face_h / 2]])
    img_p = np.array([apply(P, p) for p in paper]) + rng.normal(0, sigma, (4, 2))
    img_f = np.array([apply(P, p) for p in face]) + rng.normal(0, sigma, (4, 2))
    H = paper_h(img_p, fpx=FX, c=(IMG_W / 2, IMG_H / 2))   # EXIF odak uzaklığı biliniyor
    if H is None:
        return None
    a, b = face_sides(H, img_f)
    return a - face_w / 10, b - face_h / 10


def main():
    rng = np.random.default_rng(2026)
    faces = [(300, 200), (500, 400), (800, 500)]       # mm: küçük kutu, bavul, büyük bavul
    angles = [0, 20, 40, 60, 70]
    sigmas = [2, 5, 10]
    n = 400
    rows = []
    for fw, fh in faces:
        for ang in angles:
            for sg in sigmas:
                errs = []
                for _ in range(n):
                    r = trial(rng, fw, fh, ang, sg)
                    if r is not None:
                        errs.extend(r)
                e = np.abs(np.array(errs))
                rows.append(dict(yuz_cm=f"{fw/10:.0f}x{fh/10:.0f}", aci_derece=ang, sigma_px=sg,
                                 ort_mutlak_hata_cm=round(float(e.mean()), 3),
                                 p95_hata_cm=round(float(np.percentile(e, 95)), 3),
                                 en_kotu_cm=round(float(e.max()), 3)))
    out = Path(__file__).with_name("a4_sonuclar.csv")
    with open(out, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)

    lines = ["# A4 referanslı ölçüm — hata benzetimi (Monte Carlo)", "",
             f"Tohum = 2026; her hücre {n} deneme × 2 kenar; kamera 4032×3024 px, yatay görüş açısı {HFOV_DEG}°;",
             "kâğıt yüzün ortasında, yüz görüntünün ~%70'ini kaplıyor; köşe işaretleme hatası N(0, σ) piksel.", "",
             "Ortalama mutlak hata (cm) — satır: yüz ve açı, sütun: σ", "",
             "| Yüz (cm) | Açı | σ = 2 px | σ = 5 px | σ = 10 px |", "|---|---|---|---|---|"]
    for fw, fh in faces:
        for ang in angles:
            cells = [r for r in rows if r["yuz_cm"] == f"{fw/10:.0f}x{fh/10:.0f}" and r["aci_derece"] == ang]
            lines.append(f"| {fw/10:.0f}×{fh/10:.0f} | {ang}° | " +
                         " | ".join(f"{c['ort_mutlak_hata_cm']:.2f}" for c in cells) + " |")
    worst5 = max(r["ort_mutlak_hata_cm"] for r in rows if r["sigma_px"] == 5)
    lines += ["", f"σ = 5 px'te en kötü ortalama hata: {worst5:.2f} cm "
              f"({'±3 cm sınırının altında' if worst5 < 3 else '±3 cm sınırının ÜSTÜNDE'}).",
              "", "Yorum için bkz. ana rapor; ham veriler a4_sonuclar.csv."]
    Path(__file__).with_name("SONUC.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("\n".join(lines))


if __name__ == "__main__":
    main()
