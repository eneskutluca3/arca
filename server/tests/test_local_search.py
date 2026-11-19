"""Yerel arama testleri."""
import random
import unittest

from arca.local_search import local_search_pack, objective
from arca.models import Item, Trunk
from arca.packing import Constraints, extreme_point_pack
from arca.instances import random_instance
from tests.test_packing import check_valid


class TestLocalSearch(unittest.TestCase):

    def test_hicbir_zaman_daha_kotu_degil(self):
        rng = random.Random(3)
        for _ in range(15):
            t, items = random_instance(rng, 10)
            base = extreme_point_pack(items, t)
            ls = local_search_pack(items, t, time_limit=0.3, seed=1)
            self.assertGreaterEqual(objective(ls), objective(base))
            check_valid(self, ls, t)

    def test_ortalamada_iyilestirir(self):
        rng = random.Random(11)
        gain = 0.0
        for _ in range(15):
            t, items = random_instance(rng, 12)
            base = extreme_point_pack(items, t).volume_utilization(t)
            ls = local_search_pack(items, t, time_limit=0.3, seed=1).volume_utilization(t)
            gain += ls - base
        self.assertGreater(gain, 0)

    def test_hepsi_sigarsa_hemen_durur(self):
        t = Trunk("t", 100, 100, 100)
        items = [Item(str(i), "k", 10, 10, 10) for i in range(5)]
        r = local_search_pack(items, t, time_limit=2.0, stop_when_all_fit=True)
        self.assertEqual(len(r.placements), 5)
        self.assertEqual(r.iterations, 1)

    def test_sure_siniri(self):
        rng = random.Random(5)
        t, items = random_instance(rng, 15)
        r = local_search_pack(items, t, time_limit=0.5, max_no_improve=10**9)
        self.assertLess(r.elapsed_s, 0.5 + 0.25)   # yüklü makinede tek iterasyon payı

    def test_dogallik_eşyalari_yatirir(self):
        # Hepsi zaten sığıyor; arama doğallığı artırmalı: tüm eşyalar en geniş yüzü altta
        from arca.local_search import naturalness
        t = Trunk("t", 120, 100, 60)
        items = [Item("a", "bavul", 70, 45, 25), Item("b", "çanta", 40, 30, 15), Item("c", "kutu", 30, 20, 10)]
        r = local_search_pack(items, t, time_limit=0.5)
        self.assertEqual(len(r.placements), 3)
        for p in r.placements:
            self.assertEqual(sorted((p.box.dx, p.box.dy))[0] * sorted((p.box.dx, p.box.dy))[1],
                             sorted((p.item.w, p.item.d, p.item.h))[1] * sorted((p.item.w, p.item.d, p.item.h))[2])
        self.assertGreater(naturalness(r, t.H), 0.7)

    def test_belirlenimci(self):
        rng = random.Random(9)
        t, items = random_instance(rng, 10)
        a = local_search_pack(items, t, time_limit=5, max_iters=300, seed=4)
        b = local_search_pack(items, t, time_limit=5, max_iters=300, seed=4)
        self.assertEqual([p.item.id for p in a.placements], [p.item.id for p in b.placements])


if __name__ == "__main__":
    unittest.main()
