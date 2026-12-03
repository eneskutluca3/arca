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

from .portfolio import default_workers, portfolio_pack, warm_up
from .suggest import suggest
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


class PackRequest(BaseModel):
    trunk: TrunkIn
    items: list[ItemIn]
    time_limit: float = Field(default=2.0, gt=0, le=2.5,
                              description="tavlama süre bütçesi (s); H2 için ≤ 2,5")
    suggestions: bool = Field(default=True, description="sığmayanlar için öneri üret (H6)")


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


class PackResponse(BaseModel):
    placements: list[PlacementOut]
    unplaced: list[UnplacedOut]
    volume_utilization: float
    elapsed_ms: float
    algorithm: str
    iterations: int
    suggestions: list[SuggestionOut] = []
    suggestions_ms: float = 0.0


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
    trunk = Trunk(req.trunk.name, req.trunk.W, req.trunk.D, req.trunk.H,
                  tuple(Box(o.x, o.y, o.z, o.dx, o.dy, o.dz) for o in req.trunk.obstacles))
    items = [Item(i.id, i.name, i.w, i.d, i.h, i.weight, i.fragile, i.upright, i.priority, i.soft, i.top_load, i.access) for i in req.items]
    # Zor (çok dolu) bagajda süre sığdırmaya harcanır; her şey sığınca en fazla 0,5 s doğallaştırılır.
    result = portfolio_pack(items, trunk, time_limit=req.time_limit, polish_time=min(0.5, req.time_limit),
                            workers=_workers())
    _log_last_request(req, result)
    sugg, sugg_ms = [], 0.0
    if req.suggestions and result.unplaced:
        import time
        t0 = time.perf_counter()
        sugg = suggest(items, trunk, result, time_budget=0.8)   # plan + öneri toplamı < 3 s (H2)
        sugg_ms = (time.perf_counter() - t0) * 1000
    return PackResponse(
        placements=[PlacementOut(step=p.step, item_id=p.item.id, name=p.item.name,
                                 x=p.box.x, y=p.box.y, z=p.box.z,
                                 dx=p.box.dx, dy=p.box.dy, dz=p.box.dz,
                                 squeezed=p.item.is_squeezed(p.box.dx, p.box.dy, p.box.dz))
                    for p in result.placements],
        unplaced=[UnplacedOut(item_id=u.id, name=u.name) for u in result.unplaced],
        volume_utilization=result.volume_utilization(trunk),
        elapsed_ms=result.elapsed_s * 1000,
        algorithm=result.algorithm,
        iterations=result.iterations,
        suggestions=[SuggestionOut(item_id=x.item_id, item_name=x.item_name, cabin_place=x.cabin_place,
                                   removals=[RemovalOut(**vars(o)) for o in x.removals]) for x in sugg],
        suggestions_ms=sugg_ms,
    )


# ---------- Topluluk araç listesi (3.12) ----------

class CommunityVehicleIn(BaseModel):
    marka: str
    model: str
    kasa: str
    yillar: str = ""
    uzunluk: float = Field(description="taban derinliği, cm")
    genislik_dar: float = Field(description="en dar genişlik, cm")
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
