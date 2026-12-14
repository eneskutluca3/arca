"""Plan kalite denetimi: bir planın fiziksel kurallara ve "insan gözüyle mantığa" uygunluğu.

Algoritmadan BAĞIMSIZ yazılmıştır (yerleştirme kodunu çağırmaz); böylece algoritmanın
kendi kurallarını doğru uyguladığı dışarıdan doğrulanır.

İhlaller (olmaması gerekenler):
  disari          eşya bagajın dışına taşıyor
  cakisma         iki eşya (ya da eşya ile engel) iç içe
  havada          tabanının %70'inden azı bir yüzeye oturuyor
  kirilgan_ustu   kırılgan eşyanın üstünde başka eşya var
  kirilgan_zemin  kırılgan eşya sert zemine (≥ %90) oturmuyor
  yumusak_ustu    yumuşak eşyanın (çanta) üstünde sert eşya var
  agir_ustte      üstteki eşya alttakinden 5 kg'dan fazla ağır
  yukleme_sirasi  bir eşya, kendisinden ÖNCE yüklenmesi gereken bir eşyanın önünü kapatıyor
  erisim          "kapağa yakın" eşyanın önünde ya da üstünde başka eşya var
  kullanici       eşya, kullanıcının "şuraya koyma / daha öne koy" yönlendirmesine uymuyor
Doğallık göstergeleri (büyük olan iyi, 0–1):
  yatiklik        eşyalar en geniş yüzleri altta mı (hacimle ağırlıklı)
  agir_alcak      ağır eşyalar alçakta mı (1 − ağırlıkla ağırlıklı merkez yüksekliği / H)
"""
from __future__ import annotations

from dataclasses import dataclass, field

from .models import Box, PackingResult, Trunk

EPS = 1e-6
SUPPORT = 0.7
FRAGILE_SUPPORT = 0.9
DEFORM_SUPPORT = 0.45   # şekil alabilen eşya (poşet) altındakinin üstüne yayılır (15.12)
HEAVY_TOL = 5.0


def _xy(a: Box, b: Box) -> float:
    wx = min(a.x2, b.x2) - max(a.x, b.x)
    wy = min(a.y2, b.y2) - max(a.y, b.y)
    return wx * wy if wx > EPS and wy > EPS else 0.0


def _on(a: Box, b: Box) -> bool:
    """a, b'nin üstüne oturuyor mu?"""
    return abs(b.z2 - a.z) <= 1e-3 and _xy(a, b) > 0


def _support(a: Box, below: list[Box]) -> float:
    if a.z <= EPS:
        return 1.0
    return min(1.0, sum(_xy(a, s) for s in below if abs(s.z2 - a.z) <= 1e-3) / (a.dx * a.dy))


@dataclass
class Report:
    violations: list[str] = field(default_factory=list)
    yatiklik: float = 0.0
    agir_alcak: float = 0.0

    @property
    def ok(self) -> bool:
        return not self.violations


def check(result: PackingResult, trunk: Trunk) -> Report:
    rep = Report()
    pl = result.placements
    obs = list(trunk.obstacles)
    for k, p in enumerate(pl):
        b, it = p.box, p.item
        if b.x < -EPS or b.y < -EPS or b.z < -EPS or b.x2 > trunk.W + EPS or b.y2 > trunk.D + EPS or b.z2 > trunk.H + EPS:
            rep.violations.append(f"disari:{it.name}")
        for o in obs:
            if b.overlaps(o):
                rep.violations.append(f"cakisma:{it.name}/engel")
        for q in pl[:k]:
            if b.overlaps(q.box):
                rep.violations.append(f"cakisma:{it.name}/{q.item.name}")
        earlier = obs + [q.box for q in pl[:k]]
        if _support(b, earlier) < (DEFORM_SUPPORT if it.deformable else SUPPORT) - EPS:
            rep.violations.append(f"havada:{it.name}")
        if it.fragile and b.z > EPS:
            rigid = obs + [q.box for q in pl[:k] if not q.item.soft]
            if _support(b, rigid) < FRAGILE_SUPPORT - EPS:
                rep.violations.append(f"kirilgan_zemin:{it.name}")
        for q in pl:
            if q is p or q.item.can_carry(it):
                continue
            ox = min(b.x2, q.box.x2) - max(b.x, q.box.x)
            oy = min(b.y2, q.box.y2) - max(b.y, q.box.y)
            if ox > EPS and oy > EPS and b.z >= q.box.z2 - 1e-3 and not _on(b, q.box):
                rep.violations.append(f"kirilgan_yukarisi:{q.item.name}<-{it.name}")   # üstü boş kalmalı
        for q in pl:
            if q is p or not _on(b, q.box):
                continue
            if not q.item.can_carry(it):
                rep.violations.append(f"kirilgan_ustu:{q.item.name}<-{it.name}")
            if q.item.soft and not it.soft:
                rep.violations.append(f"yumusak_ustu:{q.item.name}<-{it.name}")
            if it.weight > q.item.weight + HEAVY_TOL + EPS:
                rep.violations.append(f"agir_ustte:{q.item.name}<-{it.name}")
        # yükleme sırası: daha önce yüklenmiş bir eşyanın tam önünde (ağız tarafı) duruyorsa o eşya
        # sonradan itilerek konamazdı → p, kendinden önce gelen q'nun önünü kapatmamalı... ve tersi:
        for q in pl[k + 1:]:
            qb = q.box
            if (b.y >= qb.y2 - EPS and b.x < qb.x2 - EPS and qb.x < b.x2 - EPS
                    and b.z < qb.z2 - EPS and qb.z < b.z2 - EPS):
                rep.violations.append(f"yukleme_sirasi:{it.name} önce konmuş ama {q.item.name} arkasında")
        if it.zone or it.avoid:
            from .packing import user_ok
            if not user_ok(b, it):
                rep.violations.append(f"kullanici:{it.name}")
        # erişim: "kapağa yakın" eşyanın önü (ağız tarafı) ve üstü boş olmalı
        if it.access:
            for q in pl:
                if q is p:
                    continue
                qb = q.box
                xo = b.x < qb.x2 - EPS and qb.x < b.x2 - EPS
                yo = b.y < qb.y2 - EPS and qb.y < b.y2 - EPS
                zo = b.z < qb.z2 - EPS and qb.z < b.z2 - EPS
                if (xo and yo and qb.z >= b.z2 - 1e-3) or (xo and zo and qb.y >= b.y2 - EPS):
                    rep.violations.append(f"erisim:{it.name}<-{q.item.name}")

    if pl:
        tv = sum(p.box.volume for p in pl)
        flat = 0.0
        for p in pl:
            a, bb, c = sorted((p.item.w, p.item.d, p.item.h))
            flat += p.box.volume * (p.box.dx * p.box.dy) / (bb * c)
        rep.yatiklik = flat / tv
        w = [p.item.weight for p in pl]
        if sum(w) <= 0:
            w = [p.box.volume for p in pl]
        cog = sum(wi * (p.box.z + p.box.dz / 2) for wi, p in zip(w, pl)) / sum(w)
        rep.agir_alcak = 1 - cog / trunk.H
    return rep
