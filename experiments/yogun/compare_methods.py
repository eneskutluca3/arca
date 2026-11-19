"""Zor örneklerde yöntem karşılaştırması (geliştirme için): n = 12, doluluk %90, yalnız geometri."""
from __future__ import annotations

import random
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "server"))
sys.path.insert(0, str(HERE))

from run_dense import instance                     # noqa: E402
from arca.exact import exact_pack                  # noqa: E402
from arca.local_search import local_search_pack   # noqa: E402
from arca.packing import Constraints               # noqa: E402
from arca.vehicles import load_csv                 # noqa: E402

rng = random.Random(7)
trunks = [v.trunk() for v in load_csv() if v.id in ("renault-clio-4", "dacia-duster-3")]
cases = [(t, instance(t, 0.9, 12, rng)) for t in trunks for _ in range(5)]
geo = Constraints.geometry_only()
for name, fn in [
    ("SA 1 s", lambda t, it: local_search_pack(it, t, constraints=geo, time_limit=1.0, stop_when_all_fit=True)),
    ("SA 2.5 s", lambda t, it: local_search_pack(it, t, constraints=geo, time_limit=2.5, stop_when_all_fit=True)),
    ("CP-SAT 2.5 s", lambda t, it: exact_pack(it, t, time_limit=2.5).result),
]:
    ok, t0 = 0, time.perf_counter()
    for t, it in cases:
        r = fn(t, it)
        ok += not r.unplaced
    print(f"{name:14s} hepsi sığdı: {ok}/{len(cases)}  ({time.perf_counter() - t0:.1f} s)")
