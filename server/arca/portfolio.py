"""Paralel portföy: birbirini tamamlayan birkaç arama yöntemi aynı anda, ayrı işlemci çekirdeklerinde.

NEDEN
-----
Hepsinin kurallara uyarak sığdığı bilinen çok dolu örneklerde (experiments/yogun/) her yöntemin
çözebildiği örnekler FARKLI çıktı: biri EMS kod çözücüsüyle, biri uç noktalarla, biri rastgele
dalışlarla başarılı. Aynı süre sınırı içinde hepsini ayrı çekirdeklerde çalıştırıp en iyi sonucu
seçmek, tek yönteme göre çok daha fazla örneği çözer (ör. 12–16 eşya, %90 doluluk, kurallı:
3/32 → 10/32). Süre artmaz; yalnızca boştaki çekirdekler kullanılır (MacBook Air: 8 çekirdek).

YÖNTEMLER (öncelik sırası; çekirdek sayısı kadarı çalışır)
    1. ems-sa   : EMS kod çözücü + benzetimli tavlama (tohum 0)    ← kurallı durumda en güçlü
    2. ep-sa    : uç nokta + benzetimli tavlama (eski yöntem, aynen) ← hiçbir zaman eskiden kötü olmaz
    3. cpsat    : kurallı CP-SAT modeli + onarım (cpsat_rules.py)  ← çok dolu bagajda kesin arama
    4. ems-sa-1 : EMS + tavlama, farklı tohum (farklı arama yolu)
    5. dive     : rastgeleleştirilmiş açgözlü dalışlar (temas puanı) ← sıkı geometride güçlü
SEÇİM: local_search.objective ile (önce öncelikli hacim, sonra toplam hacim, sonra doğallık).
"""
from __future__ import annotations

import os
from concurrent.futures import ProcessPoolExecutor
from typing import Sequence

from .deform_fill import fill_deformables
from .local_search import local_search_pack, objective
from .models import Item, PackingResult, Trunk
from .packing import MERITS, Constraints
from .dive import dive_pack

import importlib.util

# CP-SAT (OR-Tools) kurulu değilse o yöntem atlanır; servis yine çalışır (2.12: Mac'te ortools eksikti → 500 hatası)
HAS_ORTOOLS = importlib.util.find_spec("ortools") is not None
METHODS = tuple(m for m in ("ems-sa", "ep-sa", "cpsat", "ems-sa-1", "dive") if m != "cpsat" or HAS_ORTOOLS)
_pool: ProcessPoolExecutor | None = None
CPSAT_WORKERS = max(1, min(4, (os.cpu_count() or 2) // 2))   # CP-SAT'ın kendi iç iş parçacıkları


def default_workers() -> int:
    return max(1, min(len(METHODS), (os.cpu_count() or 1) - 1))


def run_method(name: str, items: Sequence[Item], trunk: Trunk, constraints: Constraints,
               time_limit: float, polish_time: float | None) -> PackingResult:
    if name == "ems-sa":
        r = local_search_pack(items, trunk, constraints=constraints, time_limit=time_limit,
                              polish_time=polish_time, seed=0)
    elif name == "ems-sa-1":
        r = local_search_pack(items, trunk, constraints=constraints, time_limit=time_limit,
                              polish_time=polish_time, seed=1)
    elif name == "ep-sa":
        r = local_search_pack(items, trunk, constraints=constraints, time_limit=time_limit,
                              polish_time=polish_time, seed=0, modes=MERITS, init_modes=MERITS,
                              t0=0.03, t1=0.0005)
    elif name == "cpsat":
        from .cpsat_rules import cpsat_rules_pack
        r = cpsat_rules_pack(items, trunk, constraints=constraints, time_limit=max(0.3, time_limit - 0.4),
                             workers=CPSAT_WORKERS)
    elif name == "dive":
        r = dive_pack(items, trunk, constraints=constraints, time_limit=time_limit)
    else:
        raise ValueError(name)
    r.algorithm = f"{name}: {r.algorithm}"
    return r


def _pool_for(workers: int) -> ProcessPoolExecutor:
    global _pool
    if _pool is None or _pool._max_workers < workers:   # noqa: SLF001
        _pool = ProcessPoolExecutor(max_workers=workers)
    return _pool


def warm_up(workers: int | None = None) -> None:
    """Sunucu açılırken işçi süreçlerini başlat (ilk istekte bekleme olmasın)."""
    w = workers or default_workers()
    if w > 1:
        list(_pool_for(w).map(abs, range(w)))


def best_of(results: Sequence[PackingResult], items: Sequence[Item], trunk: Trunk) -> PackingResult:
    total = sum(it.volume for it in items) or 1.0
    prio = sum(it.volume for it in items if it.priority)
    return max(results, key=lambda r: objective(r, total, prio, trunk.H))


def seed_runs(items: Sequence[Item], trunk: Trunk, constraints: Constraints, seeds: Sequence[int],
              time_limit: float, workers: int | None = None) -> list[PackingResult]:
    """Aynı eşyalarla farklı tohumlardan kısa tavlama aramaları (alternatif planlar için, 9.12).
    Çekirdeklere paralel dağıtılır; tek çekirdekte süre tohum sayısına bölünür."""
    w = workers or default_workers()
    if w <= 1:
        per = time_limit / max(1, len(seeds))
        return [local_search_pack(items, trunk, constraints=constraints, time_limit=per, polish_time=per / 3, seed=s)
                for s in seeds]
    pool = _pool_for(w)
    futs = [pool.submit(local_search_pack, list(items), trunk, constraints=constraints, time_limit=time_limit,
                        polish_time=time_limit / 3, seed=s) for s in seeds]
    return [f.result() for f in futs]


def portfolio_pack(items: Sequence[Item], trunk: Trunk, *, constraints: Constraints = Constraints(),
                   time_limit: float = 2.0, polish_time: float | None = None,
                   workers: int | None = None, collect: list | None = None) -> PackingResult:
    """collect verilirse her yöntemin sonucu ona eklenir (alternatif planlar için aday havuzu)."""
    w = workers or default_workers()
    names = METHODS[:w]
    if w <= 1:
        r = run_method(names[0], items, trunk, constraints, time_limit, polish_time)
        if collect is not None:
            collect.append(r)
        return fill_deformables(r, items, trunk, constraints)
    pool = _pool_for(w)
    futs = [pool.submit(run_method, n, list(items), trunk, constraints, time_limit, polish_time) for n in names]
    results = [f.result() for f in futs]
    if collect is not None:
        collect.extend(results)
    best = best_of(results, items, trunk)
    best.iterations = sum(r.iterations for r in results)
    best.elapsed_s = max(r.elapsed_s for r in results)
    # dışarıda kalan poşet / torba gibi şekil alabilen eşyalar kalan boşlukların biçiminde denenir (15.12)
    return fill_deformables(best, items, trunk, constraints)
