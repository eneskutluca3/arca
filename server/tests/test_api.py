"""Servis (FastAPI) testleri.  Çalıştırma:  cd server && python3 -m unittest -v"""
import unittest

from fastapi.testclient import TestClient

from arca.api import app

client = TestClient(app)

TRUNK = {"name": "Test", "W": 100, "D": 90, "H": 50,
         "obstacles": [{"x": 0, "y": 30, "z": 0, "dx": 15, "dy": 35, "dz": 20}]}


class TestAPI(unittest.TestCase):

    def test_health(self):
        r = client.get("/health")
        self.assertEqual(r.status_code, 200)
        self.assertEqual(r.json(), {"status": "ok"})

    def test_pack_plan_doner(self):
        body = {"trunk": TRUNK, "items": [
            {"id": "a", "name": "Bavul", "w": 60, "d": 40, "h": 25, "weight": 15},
            {"id": "b", "name": "Çanta", "w": 30, "d": 20, "h": 20, "fragile": True},
            {"id": "c", "name": "Dev kutu", "w": 200, "d": 200, "h": 200},
        ], "time_limit": 0.3}
        r = client.post("/pack", json=body)
        self.assertEqual(r.status_code, 200)
        data = r.json()
        self.assertEqual([p["step"] for p in data["placements"]], list(range(1, len(data["placements"]) + 1)))
        self.assertEqual({p["item_id"] for p in data["placements"]}, {"a", "b"})
        self.assertEqual(data["unplaced"], [{"item_id": "c", "name": "Dev kutu"}])
        self.assertGreater(data["volume_utilization"], 0)
        self.assertIn("simulated-annealing", data["algorithm"])
        self.assertLess(data["elapsed_ms"], 3000)                   # H2

    def test_gecersiz_olcu_reddedilir(self):
        body = {"trunk": TRUNK, "items": [{"id": "a", "name": "x", "w": -5, "d": 10, "h": 10}]}
        r = client.post("/pack", json=body)
        self.assertEqual(r.status_code, 422)   # doğrulama hatası

    def test_sure_siniri_asilamaz(self):
        r = client.post("/pack", json={"trunk": TRUNK, "items": [], "time_limit": 10})
        self.assertEqual(r.status_code, 422)

    def test_bos_liste(self):
        r = client.post("/pack", json={"trunk": TRUNK, "items": []})
        self.assertEqual(r.status_code, 200)
        self.assertEqual(r.json()["placements"], [])


if __name__ == "__main__":
    unittest.main()
