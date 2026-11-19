"""Uç nokta sezgiseli birim testleri.  Çalıştırma:  cd server && python3 -m unittest -v"""
import random
import time
import unittest

from arca.models import Box, Item, Placement, Trunk
from arca.instances import random_instance
from arca.packing import HEAVY_TOL_KG, Constraints, extreme_point_pack, is_valid_position, support_fraction


def check_valid(tc: unittest.TestCase, result, trunk: Trunk, support_ratio=0.7):
    """Her çözümde geçerli olması gereken fiziksel kurallar."""
    boxes = [p.box for p in result.placements]
    for b in boxes:
        tc.assertTrue(b.x >= -1e-6 and b.y >= -1e-6 and b.z >= -1e-6, "negatif koordinat")
        tc.assertTrue(b.x2 <= trunk.W + 1e-6 and b.y2 <= trunk.D + 1e-6 and b.z2 <= trunk.H + 1e-6,
                      "bagaj dışına taşma")
        for o in trunk.obstacles:
            tc.assertFalse(b.overlaps(o), "engelle çakışma")
    for i in range(len(boxes)):
        for j in range(i + 1, len(boxes)):
            tc.assertFalse(boxes[i].overlaps(boxes[j]), f"çakışma: {i}-{j}")
    # destek: her kutu, kendinden ÖNCE konanların üstüne oturmalı (yükleme sırası)
    for k, b in enumerate(boxes):
        below = list(trunk.obstacles) + boxes[:k]
        tc.assertGreaterEqual(support_fraction(b, below), support_ratio - 1e-6, "havada duran kutu")
    # kırılgan üste / ağır alta / yükleme sırası (yerleştirme sırasıyla)
    for k, p in enumerate(result.placements):
        b = p.box
        for q in result.placements[:k]:
            touching = abs(q.box.z2 - b.z) <= 1e-3 and (min(b.x2, q.box.x2) - max(b.x, q.box.x) > 0
                                                       and min(b.y2, q.box.y2) - max(b.y, q.box.y) > 0)
            tc.assertFalse(q.item.fragile and touching, "kırılganın üstüne eşya konmuş")
            tc.assertFalse(touching and p.item.weight > q.item.weight + HEAVY_TOL_KG + 1e-9, "ağır eşya hafifin üstünde")
            tc.assertFalse(touching and q.item.soft and not p.item.soft, "yumuşak eşyanın üstüne sert eşya")
            blocks = (q.box.y >= b.y2 - 1e-6 and q.box.x < b.x2 - 1e-6 and b.x < q.box.x2 - 1e-6
                      and q.box.z < b.z2 - 1e-6 and b.z < q.box.z2 - 1e-6)
            tc.assertFalse(blocks, "yükleme sırası ihlali: önceki eşya önünü kapatıyor")
    # her eşya ya yerleşti ya listede
    tc.assertEqual(len(result.placements) + len(result.unplaced),
                   len({p.item.id for p in result.placements} | {u.id for u in result.unplaced}))


class TestExtremePoint(unittest.TestCase):

    def test_tek_esya_kosede(self):
        t = Trunk("t", 100, 100, 100)
        r = extreme_point_pack([Item("a", "a", 10, 10, 10)], t)
        self.assertEqual(len(r.placements), 1)
        b = r.placements[0].box
        self.assertEqual((b.x, b.y, b.z), (0, 0, 0))

    def test_sigmayan_esya_listelenir(self):
        t = Trunk("t", 100, 100, 50)
        r = extreme_point_pack([Item("a", "büyük", 120, 120, 120)], t)
        self.assertEqual(len(r.placements), 0)
        self.assertEqual([u.id for u in r.unplaced], ["a"])

    def test_dondurerek_sigar(self):
        # boy 80 > derinlik 40 → eşya döndürülmeli
        t = Trunk("t", W=100, D=40, H=50)
        r = extreme_point_pack([Item("a", "a", w=30, d=80, h=20)], t)
        self.assertEqual(len(r.placements), 1)
        check_valid(self, r, t)

    def test_dik_esya_yatirilmaz(self):
        # yükseklik 60 > bagaj 50: dik durması gereken eşya sığmaz, serbest eşya yatırılır
        t = Trunk("t", W=100, D=100, H=50)
        dik = extreme_point_pack([Item("a", "a", 30, 30, 60, upright=True)], t)
        serbest = extreme_point_pack([Item("a", "a", 30, 30, 60)], t)
        self.assertEqual(len(dik.placements), 0)
        self.assertEqual(len(serbest.placements), 1)
        self.assertLessEqual(serbest.placements[0].box.dz, 50)

    def test_engelle_cakismaz(self):
        t = Trunk("t", W=100, D=100, H=50, obstacles=(Box(0, 0, 0, 30, 100, 20),))
        r = extreme_point_pack([Item("a", "a", 50, 50, 30)], t)
        self.assertEqual(len(r.placements), 1)
        check_valid(self, r, t)

    def test_engelin_ustune_konabilir(self):
        # zemin tamamen dolu olmasa bile davlumbazın üstü destek sayılır
        t = Trunk("t", W=40, D=40, H=60, obstacles=(Box(0, 0, 0, 40, 40, 20),))
        r = extreme_point_pack([Item("a", "a", 40, 40, 30)], t)
        self.assertEqual(len(r.placements), 1)
        self.assertAlmostEqual(r.placements[0].box.z, 20)

    def test_tam_doldurma(self):
        # 8 adet 50'lik küp 100³ hacmi tamamen doldurur
        t = Trunk("t", 100, 100, 100)
        items = [Item(f"k{i}", "küp", 50, 50, 50) for i in range(8)]
        r = extreme_point_pack(items, t)
        self.assertEqual(len(r.placements), 8)
        self.assertAlmostEqual(r.volume_utilization(t), 1.0)
        check_valid(self, r, t)

    def test_rastgele_ornekler_gecerli(self):
        rng = random.Random(42)
        for _ in range(50):
            t, items = random_instance(rng, rng.randint(3, 15))
            r = extreme_point_pack(items, t)
            check_valid(self, r, t)

    def test_15_esya_3_saniyeden_kisa(self):
        # H2 ön kontrolü (asıl H2 deneyi experiments/H2'de)
        rng = random.Random(7)
        worst = 0.0
        for _ in range(20):
            t, items = random_instance(rng, 15)
            start = time.perf_counter()
            extreme_point_pack(items, t)
            worst = max(worst, time.perf_counter() - start)
        self.assertLess(worst, 3.0)


class TestConstraints(unittest.TestCase):

    def test_kirilganin_ustune_konmaz(self):
        t = Trunk("t", W=50, D=50, H=60)
        kirilgan = Item("k", "kırılgan", 50, 50, 20, weight=5, fragile=True)
        normal = Item("n", "normal", 50, 50, 20, weight=5)
        zorla = extreme_point_pack([kirilgan, normal], t, order=[kirilgan, normal])
        self.assertEqual([u.id for u in zorla.unplaced], ["n"])           # üstüne konamadı
        dogal = extreme_point_pack([kirilgan, normal], t)                   # varsayılan sıra: kırılgan sona
        self.assertEqual(len(dogal.placements), 2)
        self.assertEqual(dogal.placements[-1].item.id, "k")                 # kırılgan en üstte

    def test_yumusak_ustune_sert_konmaz(self):
        """7. kural: çantanın üstüne kutu/bavul konmaz (çanta ezilir, kutu devrilir)."""
        t = Trunk("t", W=50, D=50, H=60)
        canta = Item("c", "çanta", 50, 50, 20, weight=5, soft=True)
        kutu = Item("k", "kutu", 50, 50, 20, weight=3)
        zorla = extreme_point_pack([canta, kutu], t, order=[canta, kutu])
        self.assertEqual([u.id for u in zorla.unplaced], ["k"])
        dogal = extreme_point_pack([canta, kutu], t)                        # çanta sona → üste
        self.assertEqual(len(dogal.placements), 2)
        self.assertEqual(max(dogal.placements, key=lambda p: p.box.z).item.id, "c")

    def test_yumusak_ustune_yumusak_konabilir(self):
        t = Trunk("t", W=50, D=50, H=60)
        c1 = Item("c1", "çanta 1", 50, 50, 20, weight=5, soft=True)
        c2 = Item("c2", "çanta 2", 50, 50, 20, weight=3, soft=True)
        r = extreme_point_pack([c1, c2], t, order=[c1, c2])
        self.assertEqual(len(r.placements), 2)

    def test_agir_hafifin_ustune_konmaz(self):
        t = Trunk("t", W=50, D=50, H=60)
        hafif = Item("h", "hafif", 50, 50, 20, weight=2)
        agir = Item("a", "ağır", 50, 50, 20, weight=20)
        zorla = extreme_point_pack([hafif, agir], t, order=[hafif, agir])
        self.assertEqual([u.id for u in zorla.unplaced], ["a"])
        dogal = extreme_point_pack([hafif, agir], t)                        # ağır önce → alta
        self.assertEqual(len(dogal.placements), 2)
        alttaki = min(dogal.placements, key=lambda p: p.box.z)
        self.assertEqual(alttaki.item.id, "a")

    def test_yukleme_sirasi(self):
        t = Trunk("t", W=50, D=100, H=30)
        ondeki = Placement(Item("o", "öndeki", 50, 40, 30), Box(0, 60, 0, 50, 40, 30), step=1)
        aday = Box(0, 0, 0, 50, 40, 30)                                     # öndekinin arkasına
        it = Item("a", "aday", 50, 40, 30)
        self.assertFalse(is_valid_position(aday, it, t, [ondeki], Constraints()))
        self.assertTrue(is_valid_position(aday, it, t, [ondeki],
                                          Constraints(loading_order=False)))

    def test_sadece_geometri_havada_duruma_izin_verir(self):
        t = Trunk("t", W=50, D=50, H=60)
        havada = Box(0, 0, 30, 20, 20, 20)
        it = Item("a", "a", 20, 20, 20)
        self.assertFalse(is_valid_position(havada, it, t, [], Constraints()))
        self.assertTrue(is_valid_position(havada, it, t, [], Constraints.geometry_only()))


if __name__ == "__main__":
    unittest.main()
