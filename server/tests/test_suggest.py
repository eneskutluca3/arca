"""H6 öneri testleri."""
import unittest

from arca.local_search import local_search_pack
from arca.models import Box, Item, Trunk
from arca.suggest import cabin_place, suggest

DEMO_TRUNK = Trunk("Örnek", W=100, D=80, H=50, obstacles=(Box(0, 25, 0, 12, 35, 22), Box(88, 25, 0, 12, 35, 22)))
DEMO = [Item("1", "Büyük bavul", 70, 45, 28, 18), Item("2", "Orta bavul", 60, 40, 25, 12),
        Item("3", "Sırt çantası", 45, 30, 20, 6), Item("4", "Ayakkabı kutusu", 35, 22, 13, 1),
        Item("5", "Market kolisi", 40, 30, 30, 8), Item("6", "Kırılgan kutu", 30, 30, 30, 3, fragile=True),
        Item("7", "Laptop çantası", 42, 30, 8, 3)]


class TestSuggest(unittest.TestCase):

    def test_kabin_yeri(self):
        self.assertEqual(cabin_place(Item("a", "a", 30, 20, 25, weight=2)), "Arka ayak boşluğu")
        self.assertEqual(cabin_place(Item("a", "a", 30, 30, 30, weight=3)), "Ön yolcu ayak boşluğu")
        self.assertIsNone(cabin_place(Item("a", "ağır", 30, 20, 25, weight=15)))   # ağır → kabine önerilmez
        self.assertIsNone(cabin_place(Item("a", "dev", 200, 200, 200, weight=1)))

    def test_demo_kirilgan_icin_market_kolisi(self):
        r = local_search_pack(DEMO, DEMO_TRUNK, time_limit=1.0)
        self.assertEqual([u.name for u in r.unplaced], ["Kırılgan kutu"])
        s = suggest(DEMO, DEMO_TRUNK, r, time_budget=5.0)
        self.assertEqual(len(s), 1)
        self.assertEqual(s[0].cabin_place, "Ön yolcu ayak boşluğu")       # 3 kg, 30³ cm
        self.assertTrue(any(o.remove_names == ["Market kolisi"] for o in s[0].removals))

    def test_onerilen_cikarma_gercekten_sigar(self):
        r = local_search_pack(DEMO, DEMO_TRUNK, time_limit=1.0)
        s = suggest(DEMO, DEMO_TRUNK, r, time_budget=5.0)
        for opt in s[0].removals:
            rest = [i for i in DEMO if i.id not in opt.remove_ids]
            self.assertFalse(local_search_pack(rest, DEMO_TRUNK, time_limit=1.0).unplaced)

    def test_hepsi_sigarsa_oneri_yok(self):
        t = Trunk("t", 100, 100, 100)
        items = [Item("a", "a", 10, 10, 10)]
        r = local_search_pack(items, t)
        self.assertEqual(suggest(items, t, r), [])


if __name__ == "__main__":
    unittest.main()
