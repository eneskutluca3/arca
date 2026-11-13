"""CP-SAT ile kesin (optimum) çözüm — YALNIZCA TEST İÇİN (H3).

Formdaki gibi: "CP-SAT kesin çözücüsü yalnızca test aşamasında sezgisel
yöntemin başarısını ölçmek için kullanılır."

MATEMATİKSEL MODEL (tamsayı, cm)
--------------------------------
Kümeler: eşyalar i = 1..n; eşya i'nin izinli yönleri k ∈ K_i, boyutları (a_ik, b_ik, c_ik);
         sabit engeller o ∈ O, kutuları [X_o, X_o+A_o] × [Y_o, Y_o+B_o] × [Z_o, Z_o+C_o].

Değişkenler:
    p_i  ∈ {0,1}           eşya i bagaja konuyor mu
    r_ik ∈ {0,1}           eşya i, k yönünde mi       Σ_k r_ik = p_i
    x_i, y_i, z_i ∈ ℤ≥0    sol-arka-alt köşe
    lx_i = Σ_k a_ik r_ik,  ly_i = Σ_k b_ik r_ik,  lz_i = Σ_k c_ik r_ik   (yöne göre boyut)

Amaç:      max  Σ_i v_i p_i            (v_i = eşyanın hacmi; yerleşen toplam hacim)

Kısıtlar:
  (1) Bagaj içinde:   x_i + lx_i ≤ W,  y_i + ly_i ≤ D,  z_i + lz_i ≤ H
  (2) Çakışmama — her i < j çifti için, ikisi de konuyorsa altı ayrımdan en az biri:
        x_i + lx_i ≤ x_j  ∨  x_j + lx_j ≤ x_i  ∨
        y_i + ly_i ≤ y_j  ∨  y_j + ly_j ≤ y_i  ∨
        z_i + lz_i ≤ z_j  ∨  z_j + lz_j ≤ z_i
      (ikili değişkenler s_ij^1..6 ile: Σ s ≥ p_i + p_j − 1, her s kendi eşitsizliğini zorlar)
  (3) Engellerle çakışmama: aynı altı ayrım, sabit engel kutusuyla.

NOT — GEVŞETME (relaxation): Bu model destek, kırılgan, ağırlık ve yükleme sırası
kurallarını İÇERMEZ. Bu yüzden bulduğu optimum, kısıtlı problemin optimumu için bir
ÜST SINIRDIR: kısıtlı sezgisel çözüm bu sınıra %10'dan yakınsa, gerçek optimuma da
en az o kadar yakındır. Ayrıca sezgisel "yalnızca geometri" modunda çalıştırılarak
birebir karşılaştırma da yapılır.
"""
from __future__ import annotations

import math
import time
from dataclasses import dataclass
from typing import Sequence

from ortools.sat.python import cp_model

from .models import Box, Item, PackingResult, Placement, Trunk


@dataclass
class ExactResult:
    result: PackingResult
    status: str                 # OPTIMAL / FEASIBLE / INFEASIBLE / UNKNOWN
    upper_bound_volume: float   # çözücünün kanıtladığı en iyi sınır (cm³)

    @property
    def optimal(self) -> bool:
        return self.status == "OPTIMAL"


def _to_int(v: float, *, up: bool) -> int:
    r = round(v)
    if abs(v - r) < 1e-6:
        return int(r)
    return math.ceil(v) if up else math.floor(v)   # eşya yukarı, bagaj aşağı yuvarlanır (güvenli)


def exact_pack(items: Sequence[Item], trunk: Trunk, *, time_limit: float = 60.0,
               workers: int = 8, hint: PackingResult | None = None) -> ExactResult:
    t0 = time.perf_counter()
    m = cp_model.CpModel()
    W, D, H = (_to_int(v, up=False) for v in (trunk.W, trunk.D, trunk.H))

    p, X, Y, Z, LX, LY, LZ, R = {}, {}, {}, {}, {}, {}, {}, {}
    for i, it in enumerate(items):
        dims = [tuple(_to_int(v, up=True) for v in o) for o in it.orientations()]
        p[i] = m.NewBoolVar(f"p{i}")
        R[i] = [m.NewBoolVar(f"r{i}_{k}") for k in range(len(dims))]
        m.Add(sum(R[i]) == p[i])
        X[i], Y[i], Z[i] = m.NewIntVar(0, W, f"x{i}"), m.NewIntVar(0, D, f"y{i}"), m.NewIntVar(0, H, f"z{i}")
        LX[i] = sum(d[0] * r for d, r in zip(dims, R[i]))
        LY[i] = sum(d[1] * r for d, r in zip(dims, R[i]))
        LZ[i] = sum(d[2] * r for d, r in zip(dims, R[i]))
        m.Add(X[i] + LX[i] <= W)                                   # (1)
        m.Add(Y[i] + LY[i] <= D)
        m.Add(Z[i] + LZ[i] <= H)
        R[i] = list(zip(dims, R[i]))

    n = len(items)
    for i in range(n):                                             # (2)
        for j in range(i + 1, n):
            s = [m.NewBoolVar(f"s{i}_{j}_{k}") for k in range(6)]
            m.Add(X[i] + LX[i] <= X[j]).OnlyEnforceIf(s[0])
            m.Add(X[j] + LX[j] <= X[i]).OnlyEnforceIf(s[1])
            m.Add(Y[i] + LY[i] <= Y[j]).OnlyEnforceIf(s[2])
            m.Add(Y[j] + LY[j] <= Y[i]).OnlyEnforceIf(s[3])
            m.Add(Z[i] + LZ[i] <= Z[j]).OnlyEnforceIf(s[4])
            m.Add(Z[j] + LZ[j] <= Z[i]).OnlyEnforceIf(s[5])
            m.AddBoolOr(s + [p[i].Not(), p[j].Not()])

    for i in range(n):                                             # (3)
        for q, o in enumerate(trunk.obstacles):
            ox, oy, oz = _to_int(o.x, up=False), _to_int(o.y, up=False), _to_int(o.z, up=False)
            ox2, oy2, oz2 = _to_int(o.x2, up=True), _to_int(o.y2, up=True), _to_int(o.z2, up=True)
            s = [m.NewBoolVar(f"o{i}_{q}_{k}") for k in range(6)]
            m.Add(X[i] + LX[i] <= ox).OnlyEnforceIf(s[0])
            m.Add(X[i] >= ox2).OnlyEnforceIf(s[1])
            m.Add(Y[i] + LY[i] <= oy).OnlyEnforceIf(s[2])
            m.Add(Y[i] >= oy2).OnlyEnforceIf(s[3])
            m.Add(Z[i] + LZ[i] <= oz).OnlyEnforceIf(s[4])
            m.Add(Z[i] >= oz2).OnlyEnforceIf(s[5])
            m.AddBoolOr(s + [p[i].Not()])

    vol = [_to_int(it.w, up=True) * _to_int(it.d, up=True) * _to_int(it.h, up=True) for it in items]
    m.Maximize(sum(v * p[i] for i, v in enumerate(vol)))

    if hint is not None:                                           # sezgisel çözümü başlangıç ipucu yap
        index = {it.id: i for i, it in enumerate(items)}
        placed = {pl.item.id: pl.box for pl in hint.placements}
        for it in items:
            i = index[it.id]
            m.AddHint(p[i], 1 if it.id in placed else 0)
            if it.id in placed:
                b = placed[it.id]
                m.AddHint(X[i], round(b.x)); m.AddHint(Y[i], round(b.y)); m.AddHint(Z[i], round(b.z))

    solver = cp_model.CpSolver()
    solver.parameters.max_time_in_seconds = time_limit
    solver.parameters.num_search_workers = workers
    status = solver.Solve(m)
    status_name = solver.StatusName(status)

    res = PackingResult(algorithm="cp-sat")
    if status in (cp_model.OPTIMAL, cp_model.FEASIBLE):
        boxes = []
        for i, it in enumerate(items):
            if solver.Value(p[i]):
                (a, b, c), _ = next((d, r) for d, r in R[i] if solver.Value(r))
                boxes.append((it, Box(solver.Value(X[i]), solver.Value(Y[i]), solver.Value(Z[i]), a, b, c)))
            else:
                res.unplaced.append(it)
        boxes.sort(key=lambda t: (t[1].z, t[1].y, t[1].x))
        res.placements = [Placement(it, b, step=k + 1) for k, (it, b) in enumerate(boxes)]
    else:
        res.unplaced = list(items)
    res.elapsed_s = time.perf_counter() - t0
    bound = solver.BestObjectiveBound() if status in (cp_model.OPTIMAL, cp_model.FEASIBLE) else float("nan")
    return ExactResult(res, status_name, bound)
