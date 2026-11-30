"""Gerçekçi senaryolar ve plan kalite denetimi testleri.

Algoritmanın ürettiği her plan, algoritmadan BAĞIMSIZ yazılmış denetimden (arca.quality) geçmeli:
çantanın üstünde kutu yok, kırılganın üstü boş ve altı sağlam, ağır eşya hafifin üstünde değil,
yükleme sırası tutarlı. Ayrıca gerçek bagajlarda en az kesin çözücünün bulduğu kadar eşya yerleşmeli.
"""
import unittest

from arca.local_search import local_search_pack
from arca.models import Box, Item, Placement, PackingResult, Trunk
from arca.quality import check
from arca.scenarios import SCENARIOS, trunk_of
from arca.vehicles import load_csv

# Kesin çözücünün (CP-SAT, yalnızca geometri) bulduğu en fazla eşya sayısı — experiments/senaryolar/SONUC.md
CPSAT_MAX = {"hafta-sonu": 4, "market": 7, "aile-tatili": 7, "tatil-suv": 5, "bebekli": 5,
             "is-seyahati": 5, "tasinma": 6, "kirilgan": 6, "elektrikli": 4,
             "sikisik": 5}   # sikisik: yumuşak sırt çantası %20 sıkıştırılınca 5 eşyanın hepsi sığar (eskiden 4)

DEMO8 = [Item("bb", "Büyük bavul", 70, 45, 28, 18), Item("ob", "Orta bavul", 60, 40, 25, 12),
         Item("sc", "Sırt çantası", 45, 30, 20, 6, soft=True), Item("su", "Su kasası", 40, 27, 30, 12, upright=True),
         Item("cv", "Cam vazo kutusu", 30, 30, 30, 3, fragile=True),
         Item("lp", "Laptop çantası", 42, 30, 8, 3, fragile=True, soft=True),
         Item("ak", "Ayakkabı kutusu", 35, 22, 13, 1), Item("mk", "Market kolisi", 40, 30, 30, 8)]


class TestScenarios(unittest.TestCase):

    def test_gercekci_senaryolar(self):
        for s in SCENARIOS:
            with self.subTest(s.id):
                t = trunk_of(s)
                r = local_search_pack(list(s.items), t, max_iters=3000, time_limit=10, seed=0)
                rep = check(r, t)
                self.assertEqual(rep.violations, [])
                self.assertEqual(len(r.placements), CPSAT_MAX[s.id])   # üst sınıra ulaşıyor

    def test_ornek_esyalar_tum_araclarda_kurala_uygun(self):
        for v in load_csv():
            with self.subTest(v.id):
                t = v.trunk()
                r = local_search_pack(DEMO8, t, max_iters=3000, time_limit=10, seed=0)
                self.assertEqual(check(r, t).violations, [])


class TestQualityCheck(unittest.TestCase):
    """Denetimin kendisi de hatayı yakalamalı (yanlış planlarla)."""

    def plan(self, *pairs):
        return PackingResult(placements=[Placement(it, b, k + 1) for k, (it, b) in enumerate(pairs)])

    def test_canta_ustunde_kutu_yakalanir(self):
        t = Trunk("t", 100, 100, 100)
        canta = Item("c", "Çanta", 50, 50, 20, 5, soft=True)
        kutu = Item("k", "Kutu", 50, 50, 20, 3)
        r = self.plan((canta, Box(0, 0, 0, 50, 50, 20)), (kutu, Box(0, 0, 20, 50, 50, 20)))
        self.assertTrue(any(v.startswith("yumusak_ustu") for v in check(r, t).violations))

    def test_kirilgan_ustu_ve_havada_yakalanir(self):
        t = Trunk("t", 100, 100, 100)
        vazo = Item("v", "Vazo", 30, 30, 30, 3, fragile=True)
        kutu = Item("k", "Kutu", 30, 30, 10, 1)
        r = self.plan((vazo, Box(0, 0, 0, 30, 30, 30)), (kutu, Box(0, 0, 30, 30, 30, 10)),
                      (Item("h", "Havada", 10, 10, 10, 1), Box(60, 60, 50, 10, 10, 10)))
        v = check(r, t).violations
        self.assertTrue(any(x.startswith("kirilgan_ustu") for x in v))
        self.assertTrue(any(x.startswith("havada") for x in v))

    def test_yukleme_sirasi_yakalanir(self):
        t = Trunk("t", 100, 100, 100)
        on = Item("o", "Öndeki", 50, 20, 20, 5)
        arka = Item("a", "Arkadaki", 50, 20, 20, 5)
        # önce ağız tarafına (y = 50) konmuş, sonra arkasına (y = 0) → itilerek konamaz
        r = self.plan((on, Box(0, 50, 0, 50, 20, 20)), (arka, Box(0, 0, 0, 50, 20, 20)))
        self.assertTrue(any(x.startswith("yukleme_sirasi") for x in check(r, t).violations))


if __name__ == "__main__":
    unittest.main()
