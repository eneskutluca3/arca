"""CP-SAT kesin modeli testleri."""
import random
import unittest

from arca.exact import exact_pack
from arca.local_search import local_search_pack
from arca.models import Box, Item, Trunk
from arca.packing import Constraints, extreme_point_pack
from arca.instances import random_instance
from tests.test_packing import check_valid


def check_geometry(tc, result, trunk):
    """Kesin çözüm yalnızca geometri kurallarını sağlar (destek vb. yok)."""
    boxes = [p.box for p in result.placements]
    for b in boxes:
        tc.assertTrue(0 <= b.x and b.x2 <= trunk.W and 0 <= b.y and b.y2 <= trunk.D and 0 <= b.z and b.z2 <= trunk.H)
        for o in trunk.obstacles:
            tc.assertFalse(b.overlaps(o))
    for i in range(len(boxes)):
        for j in range(i + 1, len(boxes)):
            tc.assertFalse(boxes[i].overlaps(boxes[j]))


class TestExact(unittest.TestCase):

    def test_bilinen_optimum(self):
        # 100³ bagaja en fazla 8 adet 50'lik küp sığar → optimum 1.000.000 cm³
        t = Trunk("t", 100, 100, 100)
        items = [Item(str(i), "küp", 50, 50, 50) for i in range(9)]
        r = exact_pack(items, t, time_limit=20)
        self.assertEqual(r.status, "OPTIMAL")
        self.assertEqual(len(r.result.placements), 8)
        self.assertAlmostEqual(r.result.placed_volume, 1_000_000)
        check_geometry(self, r.result, t)

    def test_dondurme_ve_dik_durma(self):
        t = Trunk("t", W=100, D=40, H=50)
        r = exact_pack([Item("a", "a", 30, 80, 20)], t, time_limit=10)
        self.assertEqual(len(r.result.placements), 1)              # döndürülerek sığar
        r2 = exact_pack([Item("b", "b", 30, 30, 60, upright=True)], t, time_limit=10)
        self.assertEqual(len(r2.result.placements), 0)             # dik durmalı, H=50'ye sığmaz

    def test_engel(self):
        t = Trunk("t", W=50, D=50, H=50, obstacles=(Box(0, 0, 0, 50, 50, 25),))
        r = exact_pack([Item("a", "a", 50, 50, 25), Item("b", "b", 50, 50, 30)], t, time_limit=10)
        self.assertEqual([p.item.id for p in r.result.placements], ["a"])  # yalnızca üstteki 25 cm boş
        check_geometry(self, r.result, t)

    def test_kesin_cozum_sezgiselden_kotu_degil(self):
        rng = random.Random(21)
        for _ in range(8):
            t, items = random_instance(rng, 5)
            geo = Constraints.geometry_only()
            heur = local_search_pack(items, t, constraints=geo, time_limit=0.3)
            ex = exact_pack(items, t, time_limit=20, hint=heur)
            self.assertEqual(ex.status, "OPTIMAL")
            self.assertGreaterEqual(ex.result.placed_volume + 1e-6, heur.placed_volume)
            check_geometry(self, ex.result, t)


if __name__ == "__main__":
    unittest.main()
