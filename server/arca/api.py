"""Arca yerleştirme servisi (FastAPI).

iPhone uygulaması eşya listesini ve bagaj ölçülerini JSON olarak gönderir;
servis yerleştirme planını hesaplayıp geri döner. Plan, birbirini tamamlayan birkaç arama
yönteminin ayrı çekirdeklerde aynı anda çalıştırılmasıyla bulunur (bkz. portfolio.py).
Çekirdek sayısı ARCA_WORKERS ortam değişkeniyle sınırlanabilir (1 = tek yöntem).

Çalıştırma (Mac'te, server/ klasöründe):
    uvicorn arca.api:app --host 0.0.0.0 --port 8000
Belgeler (tarayıcıda):  http://localhost:8000/docs
"""
from __future__ import annotations

from typing import List, Optional

from fastapi import FastAPI
from pydantic import BaseModel, Field

from .models import Box, Item, Trunk
import os

from .portfolio import default_workers, portfolio_pack, seed_runs, warm_up
from .packing import Constraints
from .suggest import cabin_place, suggest
from . import community

app = FastAPI(title="Arca yerleştirme servisi", version="0.2.0")


def _workers() -> int:
    env = os.environ.get("ARCA_WORKERS")
    return max(1, int(env)) if env else default_workers()


@app.on_event("startup")
def _startup() -> None:
    warm_up(_workers())   # işçi süreçleri baştan açılsın; ilk plan beklemesin


# ---------- İstek / yanıt şemaları (cm, kg) ----------

class ObstacleIn(BaseModel):
    x: float = Field(ge=0)
    y: float = Field(ge=0)
    z: float = Field(ge=0)
    dx: float = Field(gt=0)
    dy: float = Field(gt=0)
    dz: float = Field(gt=0)


class TrunkIn(BaseModel):
    name: str = "Bagaj"
    W: float = Field(gt=0, description="genişlik (x)")
    D: float = Field(gt=0, description="derinlik (y), 0 = arka koltuk")
    H: float = Field(gt=0, description="yükseklik (z)")
    obstacles: list[ObstacleIn] = []


class ItemIn(BaseModel):
    id: str
    name: str
    w: float = Field(gt=0)
    d: float = Field(gt=0)
    h: float = Field(gt=0)
    weight: float = Field(default=0, ge=0)
    fragile: bool = False
    upright: bool = False
    priority: bool = False   # "mutlaka bagaja"
    soft: bool = False       # yumuşak (çanta vb.)
    top_load: str = Field(default="", description="kırılganın üstüne: none | light | any (boş = none)")
    access: bool = False     # kapağa yakın, kolay ulaşılsın
    # Kullanıcının plandan sonraki yönlendirmesi (9.12):
    zone: list[tuple[str, float, float]] = Field(default=[], description="(eksen, alt, üst): x/y merkez, z taban, cm")
    avoid: list[list[float]] = Field(default=[], description="kaçınılacak konumlar [x, y, z, dx, dy, dz]")
    cabin: bool = False      # kullanıcı "bagaja koyma, kabine alıyorum" dedi
    deformable: bool = False # şekil alabilir (poşet, yorgan…) — 11.12


class PackRequest(BaseModel):
    trunk: TrunkIn
    items: list[ItemIn]
    time_limit: float = Field(default=2.0, gt=0, le=2.5,
                              description="tavlama süre bütçesi (s); H2 için ≤ 2,5")
    suggestions: bool = Field(default=True, description="sığmayanlar için öneri üret (H6)")
    alternatives: int = Field(default=0, ge=0, le=3, description="en iyi plana ek kaç farklı plan (9.12)")
    previous: dict[str, list[float]] = Field(default={}, description="önceki plan: eşya id → [x, y, z, dx, dy, dz]; "
                                                                      "verilirse en çok benzeyen plan seçilir")


class PlacementOut(BaseModel):
    step: int
    item_id: str
    name: str
    x: float
    y: float
    z: float
    dx: float
    dy: float
    dz: float
    squeezed: bool = False   # yumuşak eşya sıkıştırılarak konuldu (yükseklik en fazla %20 az)
    reshaped: bool = False   # şekil alabilen eşya başka bir biçimde (hacim aynı) konuldu


class UnplacedOut(BaseModel):
    item_id: str
    name: str


class RemovalOut(BaseModel):
    remove_ids: list[str]
    remove_names: list[str]
    removed_volume_l: float
    removed_cabin_place: List[Optional[str]]


class SuggestionOut(BaseModel):
    item_id: str
    item_name: str
    cabin_place: Optional[str]
    removals: list[RemovalOut]


class AlternativeOut(BaseModel):
    label: str
    placements: list[PlacementOut]
    unplaced: list[UnplacedOut]
    volume_utilization: float


class PackResponse(BaseModel):
    placements: list[PlacementOut]
    unplaced: list[UnplacedOut]
    volume_utilization: float
    elapsed_ms: float
    algorithm: str
    iterations: int
    suggestions: list[SuggestionOut] = []
    suggestions_ms: float = 0.0
    alternatives: list[AlternativeOut] = []
    cabin: list[SuggestionOut] = []          # kullanıcının kabine aldığı eşyalar (kabindeki yer önerisiyle)


# ---------- Uç noktalar ----------

@app.get("/health")
def health() -> dict:
    return {"status": "ok"}


def _log_last_request(req, result) -> None:
    """Son plan isteğini ve sonucun özetini data/son_plan_istegi.json'a yazar (hata ayıklama; git'e girmez)."""
    if os.environ.get("ARCA_NO_LOG"):
        return
    try:
        import json
        from pathlib import Path
        out = Path(__file__).resolve().parents[2] / "data" / "son_plan_istegi.json"
        out.parent.mkdir(exist_ok=True)
        out.write_text(json.dumps({
            "request": req.model_dump(),
            "placed": [p.item.name for p in result.placements],
            "unplaced": [u.name for u in result.unplaced],
            "volume_utilization": result.volume_utilization(Trunk(req.trunk.name, req.trunk.W, req.trunk.D, req.trunk.H)),
            "algorithm": result.algorithm,
        }, ensure_ascii=False, indent=1), encoding="utf-8")
    except Exception:
        pass


@app.post("/pack", response_model=PackResponse)
def pack(req: PackRequest) -> PackResponse:
    import time
    t_req = time.perf_counter()
    trunk = Trunk(req.trunk.name, req.trunk.W, req.trunk.D, req.trunk.H,
                  tuple(Box(o.x, o.y, o.z, o.dx, o.dy, o.dz) for o in req.trunk.obstacles))
    # Kullanıcının yönlendirdiği eşya (zone/avoid) öncelikli sayılır: amaç onu TAŞIMAK, yerine başka eşya sığdırmak değil
    all_items = [Item(i.id, i.name, i.w, i.d, i.h, i.weight, i.fragile, i.upright,
                      i.priority or bool(i.zone) or bool(i.avoid), i.soft, i.top_load,
                      i.access, tuple((str(a), float(lo), float(hi)) for a, lo, hi in i.zone),
                      tuple(Box(*b) for b in i.avoid if len(b) == 6), i.deformable) for i in req.items]
    cabin_ids = {i.id for i in req.items if i.cabin}
    items = [it for it in all_items if it.id not in cabin_ids]
    # Zor (çok dolu) bagajda süre sığdırmaya harcanır; her şey sığınca en fazla 0,5 s doğallaştırılır.
    pool: list = []
    result = portfolio_pack(items, trunk, time_limit=req.time_limit, polish_time=min(0.5, req.time_limit),
                            workers=_workers(), collect=pool)
    alts: list = []
    if req.alternatives or req.previous:
        from . import alternatives as alt
        if req.alternatives:
            # Yalnız en iyi plana sığan eşyalarla farklı tohumlardan kısa aramalar: sıkışık bagajda hızlı
            # kod çözücüler aynı sayıda eşyayı sığdıramıyor, bunlar sığdırıyor (paralel, ~0,4 s)
            sub = [p.item for p in result.placements]
            pool += seed_runs(sub, trunk, Constraints(), seeds=(11, 12, 13, 14), time_limit=0.4, workers=_workers())
        cands = alt.candidates(items, trunk, Constraints(), pool, budget=0.25)
        if req.previous:
            pv = {k: v for k, v in req.previous.items() if len(v) in (6, 7)}
            prev = {k: (v[0] + v[3] / 2, v[1] + v[4] / 2, v[2] + v[5] / 2) for k, v in pv.items()}
            # önceki planı koruyan onarım adayları (yönlendirilen eşyalar yeniden yerleştirilir)
            moved = {it.id for it in items if it.zone or it.avoid}
            prev_boxes = {k: (Box(*v[:6]), int(v[6]) if len(v) == 7 else 0) for k, v in pv.items()}
            cands += alt.repair_from_previous(items, trunk, Constraints(), prev_boxes, moved)
            chosen = alt.closest_to_previous(result, cands, prev)
            if chosen is not result:
                chosen.algorithm = f"{chosen.algorithm} (öncekine en yakın)"
                chosen.elapsed_s = max(chosen.elapsed_s, result.elapsed_s)
                result = chosen
        alts = alt.pick(result, cands, items, trunk, k=req.alternatives)
    _log_last_request(req, result)
    sugg, sugg_ms = [], 0.0
    if req.suggestions and result.unplaced:
        t0 = time.perf_counter()
        # plan + öneri toplamı < 3 s (H2): öneriye planın bıraktığı süre kadar (en çok 0,8 s) verilir
        budget = max(0.15, min(0.8, 2.6 - (t0 - t_req)))
        sugg = suggest(items, trunk, result, time_budget=budget)
        sugg_ms = (time.perf_counter() - t0) * 1000
    return PackResponse(
        placements=[PlacementOut(step=p.step, item_id=p.item.id, name=p.item.name,
                                 x=p.box.x, y=p.box.y, z=p.box.z,
                                 dx=p.box.dx, dy=p.box.dy, dz=p.box.dz,
                                 squeezed=p.item.is_squeezed(p.box.dx, p.box.dy, p.box.dz),
                                 reshaped=p.item.is_reshaped(p.box.dx, p.box.dy, p.box.dz))
                    for p in result.placements],
        unplaced=[UnplacedOut(item_id=u.id, name=u.name) for u in result.unplaced],
        volume_utilization=result.volume_utilization(trunk),
        elapsed_ms=result.elapsed_s * 1000,
        algorithm=result.algorithm,
        iterations=result.iterations,
        suggestions=[SuggestionOut(item_id=x.item_id, item_name=x.item_name, cabin_place=x.cabin_place,
                                   removals=[RemovalOut(**vars(o)) for o in x.removals]) for x in sugg],
        suggestions_ms=sugg_ms,
        alternatives=[AlternativeOut(label=label, placements=_placements_out(r),
                                     # alternatif yalnız sığan eşyalarla aranmış olabilir: sığmayanlar tüm listeden
                                     unplaced=[UnplacedOut(item_id=u.id, name=u.name) for u in items
                                               if u.id not in {q.item.id for q in r.placements}],
                                     volume_utilization=r.volume_utilization(trunk)) for label, r in alts],
        cabin=[SuggestionOut(item_id=it.id, item_name=it.name, cabin_place=cabin_place(it), removals=[])
               for it in all_items if it.id in cabin_ids],
    )


def _placements_out(r) -> list[PlacementOut]:
    return [PlacementOut(step=p.step, item_id=p.item.id, name=p.item.name, x=p.box.x, y=p.box.y, z=p.box.z,
                         dx=p.box.dx, dy=p.box.dy, dz=p.box.dz,
                         squeezed=p.item.is_squeezed(p.box.dx, p.box.dy, p.box.dz),
                         reshaped=p.item.is_reshaped(p.box.dx, p.box.dy, p.box.dz)) for p in r.placements]


# ---------- Topluluk araç listesi (3.12) ----------

class CommunityVehicleIn(BaseModel):
    marka: str
    model: str
    kasa: str
    yillar: str = ""
    uzunluk: float = Field(description="taban derinliği, cm")
    genislik_dar: float = Field(description="en dar genişlik, cm")
    genislik_max: Optional[float] = Field(default=None, description="en geniş yer (yan cepler), cm")
    yukseklik: float
    yukseklik_tanimi: str = "raf_alti"
    hacim: Optional[float] = None
    olcum: str = "elle"          # elle | kamera
    cihaz: str = ""              # paylaşan cihazın kimliği (kendi aracını onaylayamasın diye)
    uyarilari_kabul: bool = False   # tutarsızlık uyarılarını gördü ve yine de paylaşmak istiyor


class CommunityVoteIn(BaseModel):
    cihaz: str
    uzunluk: Optional[float] = None
    genislik_dar: Optional[float] = None
    yukseklik: Optional[float] = None


@app.get("/vehicles/community")
def community_list() -> list[dict]:
    """Kullanıcıların herkesle paylaştığı araçlar (gizlenenler hariç), doğrulama durumuyla."""
    return community.load_public()


@app.post("/vehicles/community")
def community_add(v: CommunityVehicleIn) -> dict:
    """422: paylaşılamaz (açıklamalı). 409: tutarsızlık uyarıları var → kullanıcı onaylarsa uyarilari_kabul ile
    yeniden gönderilir."""
    from fastapi import HTTPException
    data = v.model_dump()
    err = community.validate(data)
    if err:
        raise HTTPException(status_code=422, detail=err)
    warns = community.warnings(data)
    if warns and not v.uyarilari_kabul:
        raise HTTPException(status_code=409, detail={"uyarilar": warns})
    rec, new = community.add(data, cihaz=v.cihaz, uyarilar=warns)
    return {"vehicle": rec, "new": new}


@app.post("/vehicles/community/{vid}/onayla")
def community_confirm(vid: str, body: CommunityVoteIn) -> dict:
    """"Benim aracım da bu, ölçüler doğru": bağımsız onay → doğrulandı."""
    from fastapi import HTTPException
    try:
        olc = {k: getattr(body, k) for k in ("uzunluk", "genislik_dar", "yukseklik")}
        return community.confirm(vid, body.cihaz, olc if any(x is not None for x in olc.values()) else None)
    except community.CommunityError as e:
        raise HTTPException(status_code=e.status, detail=e.message)


@app.post("/vehicles/community/{vid}/sikayet")
def community_report(vid: str, body: CommunityVoteIn) -> dict:
    """"Bu ölçüler yanlış" bildirimi."""
    from fastapi import HTTPException
    try:
        return community.report(vid, body.cihaz)
    except community.CommunityError as e:
        raise HTTPException(status_code=e.status, detail=e.message)
