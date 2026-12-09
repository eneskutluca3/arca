"""Yan cepler (9.12): bagaj en geniş yer kadar, iki yanda davlumbaz engeli → davlumbazın önü/arkası kullanılır."""
from arca.models import Box, Item, Trunk
from arca.portfolio import portfolio_pack
from arca.quality import check


def _arches(W, D, H, t):
    """Uygulamadaki varsayımla aynı (TrunkPreset.shape): derinliğin %27'sinden, %47'si kadar, yükseklik min(25, H/2)."""
    y, ln, h = round(D * 0.27), round(D * 0.47), min(25, H / 2)
    return (Box(0, y, 0, t, ln, h), Box(W - t, y, 0, t, ln, h))


def test_yan_cepler_ek_esya_sigdirir():
    items = [Item(str(i), f"Koli{i}", 50, 35, 50, 8) for i in range(4)]
    items += [Item(f"k{i}", f"Küçük{i}", 14, 15, 20, 1) for i in range(2)]
    dar = Trunk("Düz kutu", 100, 70, 50, ())
    cepli = Trunk("Yan cepli", 130, 70, 50, _arches(130, 70, 50, 15))
    r_dar = portfolio_pack(items, dar, time_limit=0.8, polish_time=0.2, workers=1)
    r_cep = portfolio_pack(items, cepli, time_limit=0.8, polish_time=0.2, workers=1)
    assert len(r_cep.placements) > len(r_dar.placements)
    assert not check(r_cep, cepli).violations
    # hiçbir eşya davlumbazın içine girmez
    for p in r_cep.placements:
        assert not any(p.box.overlaps(o) for o in cepli.obstacles)
