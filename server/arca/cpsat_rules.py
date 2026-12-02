"""CP-SAT ile KURALLI yerleştirme — çok dolu bagajlar için (uygulamada portföyün bir üyesi).

NEDEN
-----
Gerçek eşyalarla %85–90 dolu bagajlarda (experiments/zor) sezgisel aramalar, kesin çözücünün 1–2 s'de
bulduğu yerleşimlerin çoğunu bulamadı. Bu yüzden CP-SAT (Google OR-Tools) uygulamaya da alındı. exact.py
yalnız geometriyi çözer (test için üst sınır); burada yükleme kuralları da modele yazılır.

MODEL (exact.py'deki geometri modeli + aşağıdaki kurallar; tüm boyutlar tamsayı cm)
  Ayrım değişkenleri: her i<j çifti için s_ij^1..6 (i solunda / sağında / arkasında / önünde / altında / üstünde).
  "i ile j'nin taban izdüşümleri kesişir" ⇔ ilk dört ayrımın hiçbiri doğru değil.
  (K1) Kırılganın üstüne bir şey konmaz:     i kırılgansa her j için  s_x ∨ s_y ∨ "j, i'nin altında"
  (K2) Yumuşağın üstüne sert eşya konmaz:   i yumuşak, j sertse        aynı biçim
  (K3) Ağır alta:  ağırlık_j > ağırlık_i + 5 kg ise j, i'nin üstünde olamaz  (aynı biçim)
  (K4) Yerçekimi + destek: her eşya ya tabandadır (z_i = 0) ya da TEK bir j'nin üstüne oturur ve j
       tabanının ≥ %70'ini taşır (kırılganda ≥ %90, j sert). Doğrusal yazım için eksen başına örtüşme
       oranı seçenekleri kullanılır (ayrıntı aşağıda, K4 bloğunda).
  Amaç: yerleşen hacmi en büyükle (hepsi sığmıyorsa en çok hacim).

SONRA: Yükleme sırası çözümden çıkarılır (alttaki üsttekinden, arkadaki öndekinden önce — topolojik
sıralama) ve plan bağımsız kural denetiminden (packing.is_valid_position, kurallar 1–7: destek ≥ %70,
kırılgana sert zemin, yükleme yolu açık…) adım adım geçirilir. Geçemeyen eşya olursa CP-SAT'ın sırası ve
yönleri kod çözücülere (EMS, uç nokta) başlangıç olarak verilir; en iyi geçerli plan döner.
Böylece dönen plan HER ZAMAN tüm kurallara uyar.
"""
from __future__ import annotations

import time
from typing import Sequence

from ortools.sat.python import cp_model

from .ems import EMS_MODES, ems_pack
from .exact import _to_int
from .models import EPS, Box, Item, PackingResult, Placement, Trunk
from .packing import HEAVY_TOL_KG, MERITS, Constraints, extreme_point_pack, is_valid_position


def _solve(items: Sequence[Item], trunk: Trunk, c: Constraints, time_limit: float, workers: int):
    m = cp_model.CpModel()
    W, D, H = (_to_int(v, up=False) for v in (trunk.W, trunk.D, trunk.H))
    n = len(items)
    p, X, Y, Z, LX, LY, LZ, R = {}, {}, {}, {}, {}, {}, {}, {}
    for i, it in enumerate(items):
        dims = [tuple(_to_int(v, up=True) for v in o) for o in it.orientations()]
        p[i] = m.NewBoolVar(f"p{i}")
        r = [m.NewBoolVar(f"r{i}_{k}") for k in range(len(dims))]
        m.Add(sum(r) == p[i])
        X[i], Y[i], Z[i] = m.NewIntVar(0, W, f"x{i}"), m.NewIntVar(0, D, f"y{i}"), m.NewIntVar(0, H, f"z{i}")
        LX[i] = sum(d[0] * b for d, b in zip(dims, r))
        LY[i] = sum(d[1] * b for d, b in zip(dims, r))
        LZ[i] = sum(d[2] * b for d, b in zip(dims, r))
        m.Add(X[i] + LX[i] <= W)
        m.Add(Y[i] + LY[i] <= D)
        m.Add(Z[i] + LZ[i] <= H)
        R[i] = list(zip(dims, r))

    # ayrım değişkenleri; S[(i,j)] = [i solda, i sağda, i arkada, i önde, i altta, i üstte]
    S = {}
    for i in range(n):
        for j in range(i + 1, n):
            s = [m.NewBoolVar(f"s{i}_{j}_{k}") for k in range(6)]
            m.Add(X[i] + LX[i] <= X[j]).OnlyEnforceIf(s[0])
            m.Add(X[j] + LX[j] <= X[i]).OnlyEnforceIf(s[1])
            m.Add(Y[i] + LY[i] <= Y[j]).OnlyEnforceIf(s[2])
            m.Add(Y[j] + LY[j] <= Y[i]).OnlyEnforceIf(s[3])
            m.Add(Z[i] + LZ[i] <= Z[j]).OnlyEnforceIf(s[4])
            m.Add(Z[j] + LZ[j] <= Z[i]).OnlyEnforceIf(s[5])
            m.AddBoolOr(s + [p[i].Not(), p[j].Not()])
            S[(i, j)] = s

    def sep_xy(i, j):
        s = S[(min(i, j), max(i, j))]
        return s[:4]

    def below(a, b):
        """a, b'nin altında (a'nın üstü ≤ b'nin altı) ayrımı."""
        s = S[(min(a, b), max(a, b))]
        return s[4] if a < b else s[5]

    for o_i, o in enumerate(trunk.obstacles):                     # engeller
        ox, oy, oz = _to_int(o.x, up=False), _to_int(o.y, up=False), _to_int(o.z, up=False)
        ox2, oy2, oz2 = _to_int(o.x2, up=True), _to_int(o.y2, up=True), _to_int(o.z2, up=True)
        for i in range(n):
            s = [m.NewBoolVar(f"o{i}_{o_i}_{k}") for k in range(6)]
            m.Add(X[i] + LX[i] <= ox).OnlyEnforceIf(s[0])
            m.Add(X[i] >= ox2).OnlyEnforceIf(s[1])
            m.Add(Y[i] + LY[i] <= oy).OnlyEnforceIf(s[2])
            m.Add(Y[i] >= oy2).OnlyEnforceIf(s[3])
            m.Add(Z[i] + LZ[i] <= oz).OnlyEnforceIf(s[4])
            m.Add(Z[i] >= oz2).OnlyEnforceIf(s[5])
            m.AddBoolOr(s + [p[i].Not()])

    # (K1–K3) "j, i'nin üstünde olamaz": ya taban izdüşümleri ayrık ya da j altta
    for i, a in enumerate(items):
        for j, b in enumerate(items):
            if i == j:
                continue
            forbid = ((c.fragile_top and not a.can_carry(b)) or
                      (c.access and a.access) or
                      (c.soft_support and a.soft and not b.soft) or
                      (c.heavy_below and b.weight > a.weight + HEAVY_TOL_KG))
            if forbid:
                m.AddBoolOr(sep_xy(i, j) + [below(j, i), p[i].Not(), p[j].Not()])

    # (K4) yerçekimi + DESTEK: her eşya ya tabanda ya da TEK bir eşyanın (veya engelin) üstüne oturur ve o
    #      eşya tabanının en az %70'ini taşır (kırılgan eşyada %90 ve taşıyan sert olmalı). Alan çarpımla
    #      hesaplandığı için doğrusal değildir; bunun yerine eksen başına örtüşme oranı seçeneklerinden biri
    #      istenir: (x %100, y %70) ∨ (x %70, y %100) ∨ (x %84, y %84)   [0,84² = 0,706 ≥ 0,70]
    #      kırılgan: (%100, %90) ∨ (%90, %100) ∨ (%95, %95). Örtüşme_x ≥ α·a_i doğrusal yazılır:
    #        x_j + a_j − x_i ≥ α·a_i,   x_i + a_i − x_j ≥ α·a_i,   a_j ≥ α·a_i
    #      (Uygulamanın kural denetimi birden çok eşyanın toplam desteğini de kabul eder; model daha
    #      katıdır, bu yüzden bulduğu plan denetimden hep geçer.)
    if c.support_ratio > 0:
        NORMAL = ((100, 70), (70, 100), (84, 84))
        FRAGILE = ((100, 90), (90, 100), (95, 95))

        def overlap_ge(i, Xj, Yj, LXj, LYj, ax, ay, lit):
            for (P, LP, Q, LQ, al) in ((X[i], LX[i], Xj, LXj, ax), (Y[i], LY[i], Yj, LYj, ay)):
                m.Add(100 * (Q + LQ - P) >= al * LP).OnlyEnforceIf(lit)
                m.Add(100 * (P + LP - Q) >= al * LP).OnlyEnforceIf(lit)
                m.Add(100 * LQ >= al * LP).OnlyEnforceIf(lit)

        for i in range(n):
            fragile_i = c.fragile_top and items[i].fragile
            opts = FRAGILE if fragile_i else NORMAL
            on_floor = m.NewBoolVar(f"f{i}")
            m.Add(Z[i] == 0).OnlyEnforceIf(on_floor)
            g = []
            for j in range(n):
                if i == j:
                    continue
                if c.soft_support and items[j].soft and not items[i].soft:
                    continue                                      # sert eşya yumuşağın üstüne oturamaz
                if c.fragile_top and not items[j].can_carry(items[i]):
                    continue                                      # kırılganın üstüne oturulmaz (hafif izinli olabilir)
                if fragile_i and items[j].soft:
                    continue                                      # kırılgan sert zemine oturur
                for oi, (ax, ay) in enumerate(opts):
                    lit = m.NewBoolVar(f"g{i}_{j}_{oi}")
                    m.Add(Z[i] == Z[j] + LZ[j]).OnlyEnforceIf(lit)
                    overlap_ge(i, X[j], Y[j], LX[j], LY[j], ax, ay, lit)
                    m.AddImplication(lit, p[j])
                    g.append(lit)
            for o_i, o in enumerate(trunk.obstacles):
                ox, oy = _to_int(o.x, up=False), _to_int(o.y, up=False)
                odx, ody = _to_int(o.dx, up=False), _to_int(o.dy, up=False)
                for oi, (ax, ay) in enumerate(opts):
                    lit = m.NewBoolVar(f"go{i}_{o_i}_{oi}")
                    m.Add(Z[i] == _to_int(o.z2, up=True)).OnlyEnforceIf(lit)
                    overlap_ge(i, ox, oy, odx, ody, ax, ay, lit)
                    g.append(lit)
            m.AddBoolOr([on_floor] + g + [p[i].Not()])

    # amaç: yerleşen hacim (sıkıştırılmış yön daha az hacim sayar → yalnız gerekince seçilir)
    obj = []
    for i in range(n):
        for d, r in R[i]:
            obj.append(d[0] * d[1] * d[2] * r)
    m.Maximize(sum(obj))

    solver = cp_model.CpSolver()
    solver.parameters.max_time_in_seconds = time_limit
    solver.parameters.num_search_workers = workers
    status = solver.Solve(m)
    if status not in (cp_model.OPTIMAL, cp_model.FEASIBLE):
        return None
    out = []
    for i, it in enumerate(items):
        if solver.Value(p[i]):
            (a, b, cc), k = next(((d, k) for k, (d, r) in enumerate(R[i]) if solver.Value(r)))
            out.append((it, Box(solver.Value(X[i]), solver.Value(Y[i]), solver.Value(Z[i]), a, b, cc), k))
    return out


def _xz_overlap(a: Box, b: Box) -> bool:
    return min(a.x2, b.x2) - max(a.x, b.x) > EPS and min(a.z2, b.z2) - max(a.z, b.z) > EPS


def _xy_overlap(a: Box, b: Box) -> bool:
    return min(a.x2, b.x2) - max(a.x, b.x) > EPS and min(a.y2, b.y2) - max(a.y, b.y) > EPS


def loading_sequence(boxes: Sequence[Box]) -> list[int] | None:
    """Alttaki üsttekinden, arkadaki (aynı x–z şeridinde) öndekinden önce yüklenir. Döngü varsa None."""
    n = len(boxes)
    before = [set() for _ in range(n)]
    for i in range(n):
        for j in range(n):
            if i == j:
                continue
            a, b = boxes[i], boxes[j]
            if (abs(a.z2 - b.z) <= 1e-6 and _xy_overlap(a, b)) or (b.y >= a.y2 - 1e-6 and _xz_overlap(a, b)):
                before[j].add(i)       # i, j'den önce
    order, done = [], set()
    while len(order) < n:
        ready = sorted((i for i in range(n) if i not in done and before[i] <= done),
                       key=lambda i: (boxes[i].y, boxes[i].z, boxes[i].x))
        if not ready:
            return None
        order.append(ready[0])
        done.add(ready[0])
    return order


def cpsat_rules_pack(items: Sequence[Item], trunk: Trunk, *, constraints: Constraints = Constraints(),
                     time_limit: float = 1.5, workers: int = 4) -> PackingResult:
    t0 = time.perf_counter()
    items = list(items)
    sol = _solve(items, trunk, constraints, time_limit, workers)
    candidates: list[PackingResult] = []
    if sol:
        boxes = [b for _, b, _ in sol]
        seq = loading_sequence(boxes)
        # 1) CP-SAT planını olduğu gibi, kural denetiminden geçirerek kur
        if seq is not None:
            direct = PackingResult(algorithm="cp-sat-kurallı")
            for idx in seq:
                it, b, _ = sol[idx]
                if is_valid_position(b, it, trunk, direct.placements, constraints):
                    direct.placements.append(Placement(it, b, step=len(direct.placements) + 1))
                else:
                    direct.unplaced.append(it)
            placed_ids = {pl.item.id for pl in direct.placements} | {u.id for u in direct.unplaced}
            direct.unplaced += [it for it in items if it.id not in placed_ids]
            candidates.append(direct)
        # 1b) ONARIM: kurallardan geçen eşyalar yerinde kalır; reddedilen / yerleşmeyen eşyalar onların
        #     etrafındaki boşluklara EMS ile yeniden konur (birkaç sıra ve iki kip denenir)
        if seq is not None and candidates[0].unplaced:
            import random
            keep = list(candidates[0].placements)
            rest = list(candidates[0].unplaced)
            rng = random.Random(0)
            orders = [sorted(rest, key=lambda it: -it.volume), sorted(rest, key=lambda it: (it.fragile, it.soft, -it.volume))]
            orders += [rng.sample(rest, len(rest)) for _ in range(4)]
            for o in orders:
                for mode in EMS_MODES:
                    candidates.append(ems_pack(items, trunk, order=keep and [pl.item for pl in keep] + o or o,
                                               constraints=constraints, mode=mode, start=keep))
        # 2) CP-SAT'ın sırası ve yönleriyle kod çözücüler (kurallara göre "onarım")
        order_idx = seq if seq is not None else sorted(range(len(sol)), key=lambda k: (boxes[k].z, boxes[k].y, boxes[k].x))
        order = [sol[k][0] for k in order_idx]
        order += [it for it in items if it.id not in {o.id for o in order}]
        prefs = {it.id: k for it, _, k in sol}
        for mode in EMS_MODES:
            candidates.append(ems_pack(items, trunk, order=order, constraints=constraints, mode=mode,
                                       orientation_pref=prefs))
        for merit in MERITS:
            candidates.append(extreme_point_pack(items, trunk, order=order, constraints=constraints,
                                                 merit=merit, orientation_pref=prefs))
    if not candidates:
        r = PackingResult(algorithm="cp-sat-kurallı")
        r.unplaced = items
        r.elapsed_s = time.perf_counter() - t0
        return r
    from .local_search import objective
    tot = sum(it.volume for it in items) or 1.0
    best = max(candidates, key=lambda r: objective(r, tot, None, trunk.H))
    best.elapsed_s = time.perf_counter() - t0
    best.algorithm = "cp-sat-kurallı" if best is candidates[0] and sol and best.algorithm == "cp-sat-kurallı" else f"cp-sat→{best.algorithm}"
    return best
