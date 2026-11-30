"""Maksimal boş alan (EMS) kod çözücüsü, GRASP dalışları ve paralel portföy testleri."""
import random
import sys
import unittest
from pathlib import Path

from arca.dive import dive_pack
from arca.ems import ems_pack, update_spaces
from arca.instances import TEST_TRUNK, random_instance
from arca.local_search import local_search_pack, objective
from arca.models import Box, Item, Trunk
from arca.packing import Constraints, extreme_point_pack
from arca.portfolio import METHODS, best_of, portfolio_pack, run_method
from arca.quality import check

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "experiments" / "yogun"))
from kurali_ornekler import ruled_instance  # noqa: E402


class TestEMS(unittest.TestCase):

    def test_bos_alanlar_eksiksiz_ve_dogru(self):
        """Her EMS boştur (hiçbir kutuyla kesişmez) ve boş olan her nokta en az bir EMS'nin içindedir."""
        rng = random.Random(1)
        t = Trunk("t", 100, 80, 60)
        spaces = [(0.0, 0.0, 0.0, 100.0, 80.0, 60.0)]
        boxes = []
        for b in [Box(0, 0, 0, 40, 30, 20), Box(40, 0, 0, 30, 50, 25), Box(0, 30, 0, 25, 25, 35),
                  Box(0, 0, 20, 40, 30, 15), Box(70, 0, 0, 30, 80, 10)]:
            boxes.append(b)
            spaces = update_spaces(spaces, b, 0.0)
        for s in spaces:
            e = Box(s[0], s[1], s[2], s[3] - s[0], s[4] - s[1], s[5] - s[2])
            self.assertFalse(any(e.overlaps(b) for b in boxes), s)
        for _ in range(3000):
            p = (rng.uniform(0, t.W), rng.uniform(0, t.D), rng.uniform(0, t.H))
            if any(b.x < p[0] < b.x2 and b.y < p[1] < b.y2 and b.z < p[2] < b.z2 for b in boxes):
                continue
            self.assertTrue(any(s[0] <= p[0] <= s[3] and s[1] <= p[1] <= s[4] and s[2] <= p[2] <= s[5]
                                for s in spaces), p)

    def test_ems_planlari_kurallara_uyar(self):
        rng = random.Random(4)
        for _ in range(25):
            t, items = random_instance(rng, 12)
            for mode in ("e_zyx", "e_yzx"):
                order = rng.sample(items, len(items))
                r = ems_pack(items, t, order=order, mode=mode)
                rep = check(r, t)
                self.assertTrue(rep.ok, rep.violations)
                self.assertEqual(len(r.placements) + len(r.unplaced), len(items))

    def test_bilinen_cozumu_ems_kurabilir(self):
        """Tek sıra eşya: EMS, uç noktanın kaçırdığı köşeyi de bulmalı (tam dolu tek kat)."""
        t = Trunk("t", 90, 60, 30)
        items = [Item("a", "a", 30, 60, 30), Item("b", "b", 30, 60, 30), Item("c", "c", 30, 60, 30)]
        r = ems_pack(items, t, constraints=Constraints.geometry_only())
        self.assertFalse(r.unplaced)

    def test_kirilgan_tavana_yakin_konur(self):
        """Kırılgan eşyanın üstü boşa gideceği için EMS onu tavana en yakın biten konuma koyar."""
        t = Trunk("t", 100, 40, 50)
        alt = Item("k", "koli", 60, 40, 30, weight=8)
        cam = Item("c", "cam", 20, 20, 20, weight=1, fragile=True, upright=True)
        r = ems_pack([alt, cam], t, order=[alt, cam])
        self.assertEqual({p.item.id: p.box.z for p in r.placements}["c"], 30)   # kolinin üstünde, tavana değiyor
        r0 = ems_pack([alt, cam], t, order=[alt, cam], top_pref=False)
        self.assertEqual({p.item.id: p.box.z for p in r0.placements}["c"], 0)   # kural kapalıyken tabana


class TestDive(unittest.TestCase):

    def test_dalis_planlari_kurallara_uyar(self):
        rng = random.Random(9)
        for _ in range(10):
            t, items = random_instance(rng, 12)
            r = dive_pack(items, t, time_limit=0.2)
            self.assertTrue(check(r, t).ok, check(r, t).violations)
            self.assertEqual(len(r.placements) + len(r.unplaced), len(items))


class TestPortfolio(unittest.TestCase):

    def test_tum_yontemler_gecerli(self):
        rng = random.Random(2)
        t, items = random_instance(rng, 12)
        for m in METHODS:
            r = run_method(m, items, t, Constraints(), 0.3, None)
            self.assertTrue(check(r, t).ok, (m, check(r, t).violations))

    def test_en_iyisini_secer(self):
        rng = random.Random(3)
        t, items = random_instance(rng, 14, TEST_TRUNK)
        rs = [run_method(m, items, t, Constraints(), 0.3, None) for m in METHODS]
        b = best_of(rs, items, t)
        tot = sum(i.volume for i in items)
        self.assertEqual(objective(b, tot), max(objective(r, tot) for r in rs))

    def test_paralel_portfoy_calisir(self):
        rng = random.Random(5)
        t, items = random_instance(rng, 10)
        r = portfolio_pack(items, t, time_limit=0.5, workers=2)
        self.assertTrue(check(r, t).ok)
        self.assertIn(":", r.algorithm)          # hangi yöntemin kazandığı yazılır

    def test_yogun_kurali_ornekte_eskiden_kotu_degil(self):
        """Hepsinin kurallara uyarak sığdığı bilinen 8 eşyalık %100 dolu örneklerde portföy
        en az eski yöntem (uç nokta + tavlama) kadar eşya yerleştirir."""
        rng = random.Random(11)
        t = Trunk("Duster", 100, 66.5, 70.6)
        k = 0
        while k < 3:
            inst = ruled_instance(t, 1.0, 8, rng)
            if inst is None:
                continue
            k += 1
            items = inst[0]
            rs = [run_method(m, items, t, Constraints(), 0.5, None) for m in METHODS]
            eski = next(r for r, m in zip(rs, METHODS) if m == "ep-sa")
            self.assertGreaterEqual(len(best_of(rs, items, t).placements), len(eski.placements))


if __name__ == "__main__":
    unittest.main()


class TestSqueeze(unittest.TestCase):

    def test_yumusak_sikistirilabilir_kirilgan_degil(self):
        spor = Item("s", "Spor çantası", 60, 30, 30, 7, soft=True)
        lap = Item("l", "Laptop çantası", 42, 30, 8, 3, fragile=True, soft=True)
        bavul = Item("b", "Bavul", 55, 40, 20, 8)
        self.assertTrue(spor.squeezable)
        self.assertFalse(lap.squeezable)
        self.assertFalse(bavul.squeezable)
        self.assertEqual(len(spor.orientations()), 2 * len(spor.base_orientations()))
        self.assertEqual(lap.orientations(), lap.base_orientations())
        self.assertTrue(spor.is_squeezed(60, 30, 24))
        self.assertFalse(spor.is_squeezed(30, 30, 60))

    def test_sikistirma_yalniz_gerektiginde(self):
        """Yer varken çanta sıkıştırılmaz; 25 cm'lik boşluğa ise sıkıştırılarak (30 → 24 cm) girer."""
        spor = Item("s", "Spor çantası", 60, 30, 30, 7, soft=True)
        bol = local_search_pack([spor], Trunk("t", 100, 60, 50), time_limit=0.3)
        p = bol.placements[0]
        self.assertFalse(spor.is_squeezed(p.box.dx, p.box.dy, p.box.dz))
        dar = local_search_pack([spor], Trunk("t", 70, 35, 25), time_limit=0.3)
        self.assertEqual(len(dar.placements), 1)
        p = dar.placements[0]
        self.assertTrue(spor.is_squeezed(p.box.dx, p.box.dy, p.box.dz))
        self.assertAlmostEqual(p.box.dz, 24.0)


class TestCpsatRules(unittest.TestCase):

    def test_kurallara_uyar(self):
        from arca.cpsat_rules import cpsat_rules_pack
        rng = random.Random(21)
        for _ in range(6):
            t, items = random_instance(rng, 10)
            r = cpsat_rules_pack(items, t, time_limit=1.0, workers=2)
            rep = check(r, t)
            self.assertTrue(rep.ok, rep.violations)
            self.assertEqual(len(r.placements) + len(r.unplaced), len(items))

    def test_kirilgan_ustte_agir_altta(self):
        """CP-SAT modeli kırılganın üstüne bir şey koymaz, ağırı hafifin üstüne koymaz."""
        from arca.cpsat_rules import cpsat_rules_pack
        t = Trunk("t", 60, 40, 60)
        items = [Item("a", "Ağır koli", 60, 40, 25, 20), Item("b", "Hafif koli", 60, 40, 25, 2),
                 Item("c", "Cam", 30, 20, 10, 1, fragile=True)]
        r = cpsat_rules_pack(items, t, time_limit=2.0, workers=2)
        self.assertFalse(r.unplaced)
        z = {p.item.id: p.box.z for p in r.placements}
        self.assertLess(z["a"], z["b"])
        self.assertEqual(max(z.values()), z["c"])
        self.assertTrue(check(r, t).ok)

    def test_yukleme_sirasi(self):
        from arca.cpsat_rules import loading_sequence
        alt, ust, on = Box(0, 0, 0, 50, 40, 20), Box(0, 0, 20, 50, 40, 20), Box(0, 40, 0, 50, 20, 30)
        seq = loading_sequence([ust, on, alt])
        self.assertLess(seq.index(2), seq.index(0))     # alttaki üsttekinden önce
        self.assertLess(seq.index(2), seq.index(1))     # arkadaki öndekinden önce (x–z kesişiyor)
