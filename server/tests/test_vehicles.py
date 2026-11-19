"""H5 araç veritabanı testleri.  Çalıştırma:  cd server && python3 -m unittest -v"""
import tempfile
import unittest
from dataclasses import replace
from pathlib import Path

from arca.models import Item
from arca.packing import extreme_point_pack
from arca.vehicles import MIN_KAYIT, build_sqlite, load_csv, read_sqlite, validate


class TestVehicleData(unittest.TestCase):

    @classmethod
    def setUpClass(cls):
        cls.vehicles = load_csv()

    def test_en_az_20_model(self):
        """H5 ölçütü: en az 20 araç modeli."""
        self.assertGreaterEqual(len(self.vehicles), MIN_KAYIT)

    def test_veri_hatasiz(self):
        self.assertEqual(validate(self.vehicles), [])

    def test_her_kaydin_kaynagi_var(self):
        for v in self.vehicles:
            self.assertTrue(v.kaynak_url.startswith("https://"), v.id)

    def test_dogrulama_hatayi_yakalar(self):
        bozuk = list(self.vehicles)
        bozuk[0] = replace(bozuk[0], genislik_dar_cm=10)          # cm yerine dm girilmiş gibi
        bozuk[1] = replace(bozuk[1], id=bozuk[2].id)               # tekrar eden kimlik
        bozuk[3] = replace(bozuk[3], kaynak_url="")                # kaynaksız
        hatalar = validate(bozuk)
        self.assertTrue(any("genislik_dar_cm" in h for h in hatalar))
        self.assertTrue(any("tekrar" in h for h in hatalar))
        self.assertTrue(any("kaynak" in h for h in hatalar))

    def test_sqlite_gidis_donus(self):
        with tempfile.TemporaryDirectory() as d:
            p = Path(d) / "v.sqlite"
            build_sqlite(self.vehicles, p)
            geri = read_sqlite(p)
        self.assertEqual(sorted(v.id for v in geri), sorted(v.id for v in self.vehicles))
        a = {v.id: v for v in self.vehicles}
        for v in geri:
            self.assertEqual(v, a[v.id])

    def test_bagaj_algoritmada_kullanilabilir(self):
        """Her araç bagajına standart bir kabin bavulu (55×40×20) yerleşebilmeli."""
        bavul = Item(id="b", name="Kabin bavulu", w=55, d=40, h=20)
        for v in self.vehicles:
            t = v.trunk()
            self.assertEqual((t.W, t.D, t.H), (v.genislik_dar_cm, v.uzunluk_cm, v.yukseklik_cm))
            r = extreme_point_pack([bavul], t)
            self.assertEqual(len(r.placements), 1, v.id)


if __name__ == "__main__":
    unittest.main()
