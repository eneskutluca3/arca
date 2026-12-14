//
//  ArcaTests.swift
//  ArcaTests
//
//  Ölçüm hesaplarının birim testleri (H1 altyapısı).
//

import Foundation
import Testing
import simd
@testable import Arca

struct GeometryTests {

    @Test("Aynı noktanın uzaklığı 0 cm'dir")
    func ayniNokta() {
        let p = SIMD3<Float>(1, 2, 3)
        #expect(Geometry.distanceCM(p, p) == 0)
    }

    @Test("3-4-5 üçgeni: 50 cm")
    func ucDortBes() {
        #expect(abs(Geometry.distanceCM(SIMD3(0, 0, 0), SIMD3(0.3, 0.4, 0)) - 50) < 0.01)
    }

    @Test("Üç eksenli uzaklık: 70 cm")
    func ucEksen() {
        #expect(abs(Geometry.distanceCM(SIMD3(0, 0, 0), SIMD3(0.2, 0.3, 0.6)) - 70) < 0.01)
    }

    @Test("Yatay uzaklık y farkını yok sayar: 50 cm")
    func yatayUzaklik() {
        // Δx = 0,3  Δz = 0,4  (Δy = 0,5 yok sayılmalı)
        #expect(abs(Geometry.horizontalDistanceCM(SIMD3(0, 0, 0), SIMD3(0.3, 0.5, 0.4)) - 50) < 0.01)
    }

    @Test("Yükseklik alt noktaların ortalamasına göre: 35 cm")
    func yukseklik() {
        let base: [SIMD3<Float>] = [SIMD3(0, 0, 0), SIMD3(1, 0.02, 0), SIMD3(1, -0.02, 1)]  // ort. y = 0
        #expect(abs(Geometry.heightAboveCM(SIMD3(1, 0.35, 1), base: base) - 35) < 0.01)
    }

    @Test("60 × 40 × 30 cm kutu")
    func kutu() {
        let d = Geometry.boxDimensions(SIMD3(0, 0, 0), SIMD3(0.6, 0, 0),
                                       SIMD3(0.6, 0, 0.4), top: SIMD3(0.6, 0.3, 0.4))
        #expect(abs(d.en - 60) < 0.01)
        #expect(abs(d.boy - 40) < 0.01)
        #expect(abs(d.yukseklik - 30) < 0.01)
    }
}

@MainActor
struct ItemStoreTests {

    private func freshStore() -> ItemStore {
        ItemStore(filename: "test_\(UUID().uuidString).json")
    }

    @Test("Hacim litre olarak hesaplanır: 50×40×30 cm = 60 L")
    func hacim() {
        let it = PackItem(name: "Bavul", en: 50, boy: 40, yukseklik: 30)
        #expect(abs(it.hacimLitre - 60) < 1e-9)
    }

    @Test("Ekle, güncelle, sil")
    func ekleGuncelleSil() {
        let s = freshStore()
        var it = PackItem(name: "Kutu", en: 10, boy: 10, yukseklik: 10)
        s.add(it)
        #expect(s.items.count == 1)
        it.name = "Kutu 2"
        s.update(it)
        #expect(s.items.first?.name == "Kutu 2")
        s.delete(at: IndexSet(integer: 0))
        #expect(s.items.isEmpty)
    }

    @Test("Liste kalıcıdır: aynı dosyadan yeniden yüklenir")
    func kalicilik() {
        let name = "test_\(UUID().uuidString).json"
        let s1 = ItemStore(filename: name)
        s1.add(PackItem(name: "Çanta", en: 30, boy: 20, yukseklik: 10, kirilgan: true))
        let s2 = ItemStore(filename: name)
        #expect(s2.items.count == 1)
        #expect(s2.items.first?.kirilgan == true)
    }

    @Test("H1 CSV: AR ölçümleri 3 satır, ölçüm numarası artar, elle girilenler yok")
    func h1csv() {
        let s = freshStore()
        s.add(PackItem(name: "Kutu1", en: 60.4, boy: 40, yukseklik: 30, source: .ar,
                       gercekEn: 60, gercekBoy: 40.5, gercekYukseklik: 29.5))
        s.add(PackItem(name: "Kutu1", en: 59.8, boy: 40.2, yukseklik: 30.1, source: .ar))
        s.add(PackItem(name: "Elle", en: 1, boy: 1, yukseklik: 1, source: .manual))
        let lines = s.h1CSV().split(separator: "\n").map(String.init)
        #expect(lines.count == 1 + 6)                       // başlık + 2 ölçüm × 3 boyut
        #expect(lines[1].hasPrefix("Kutu1,Kutu1,en,60.0,1,60.4"))
        #expect(lines[4].hasPrefix("Kutu1,Kutu1,en,,2,59.8"))  // gerçek değer girilmemiş
        #expect(!lines.contains { $0.contains("Elle") })
    }
}

@MainActor
struct PackServiceTests {

    @Test("Adres düzeltme: şema eklenir, sondaki / silinir; boşsa varsayılan adres")
    func adres() {
        #expect(PackService.url(from: "192.168.1.5:8000/")?.absoluteString == "http://192.168.1.5:8000")
        #expect(PackService.url(from: "  http://mac.local:8000 ")?.absoluteString == "http://mac.local:8000")
        // 14.12: adres girilmemişse Mac'in varsayılan adresi kullanılır
        #expect(PackService.url(from: "")?.absoluteString == PackService.defaultAddress)
        #expect(PackService.url(from: "http://") == nil)
    }

    @Test("İstek: eşya alanları servis adlarıyla eşleşir")
    func istek() throws {
        let it = PackItem(name: "Bavul", en: 70, boy: 45, yukseklik: 28, agirlik: 18, kirilgan: true, yumusak: true)
        let req = PackService.makeRequest(items: [it], trunk: PackPlan.demo.trunk, timeLimit: 1)
        let json = String(decoding: try JSONEncoder().encode(req), as: UTF8.self)
        #expect(json.contains("\"time_limit\":1"))
        #expect(json.contains("\"fragile\":true"))
        #expect(json.contains("\"soft\":true"))
        #expect(json.contains("\"w\":70"))
    }

    @Test("Yanıt: plan, sığmayanlar ve öneriler çözülür")
    func yanit() throws {
        let it = PackItem(name: "Kırılgan kutu", en: 30, boy: 30, yukseklik: 30, kirilgan: true)
        let json = """
        {"placements":[{"step":1,"item_id":"\(it.id.uuidString)","name":"Kırılgan kutu","x":0,"y":0,"z":0,"dx":30,"dy":30,"dz":30}],
         "unplaced":[{"item_id":"x","name":"Koli"}],"volume_utilization":0.42,"elapsed_ms":812.5,
         "algorithm":"extreme-point + simulated-annealing","iterations":300,
         "suggestions":[{"item_id":"x","item_name":"Koli","cabin_place":null,
            "removals":[{"remove_ids":["a"],"remove_names":["Bavul"],"removed_volume_l":36.0,"removed_cabin_place":[null]}]}],
         "suggestions_ms":120.0}
        """
        let plan = try PackService.decodePlan(Data(json.utf8), items: [it], trunk: PackPlan.demo.trunk)
        #expect(plan.boxes.count == 1)
        #expect(plan.boxes[0].fragile == true)
        #expect(plan.unplaced == ["Koli"])
        #expect(plan.suggestions.first?.removals.first?.removeNames == ["Bavul"])
        #expect(plan.computeMs == 812.5)
    }
}

@MainActor
struct DemoItemsTests {
    @Test("Örnek eşyalar: 10 eşya (çok dolu yük), her eklemede yeni kimlik")
    func ornek() {
        let s = ItemStore(filename: "test_\(UUID().uuidString).json")
        s.addDemoItems()
        s.addDemoItems()
        #expect(s.items.count == 20)
        #expect(Set(s.items.map(\.id)).count == 20)
        #expect(s.items.filter(\.kirilgan).count == 4)        // cam eşya kolisi + laptop çantası, iki kez
        #expect(s.items.filter(\.yumusakMi).count == 10)      // spor, sırt, laptop, 2 poşet — iki kez
    }
}

/// Ölçüm v4: zemin düzlemi kesişimi ve dikey doğrunun ışına en yakın noktası (3.12)
struct RayGeometryTests {
    @Test("Aşağı bakan ışın zemini doğru noktada keser")
    func zeminKesisim() throws {
        // kamera 1 m yükseklikte, 45° aşağı ve ileri bakıyor → zemine 1 m ileride değer
        let p = try #require(Geometry.rayHitsHorizontal(origin: SIMD3(0, 1, 0),
                                                        direction: simd_normalize(SIMD3(0, -1, -1)), planeY: 0))
        #expect(abs(p.x) < 1e-5 && abs(p.y) < 1e-5 && abs(p.z + 1) < 1e-5)
        // yukarı bakan ışın zemine değmez
        #expect(Geometry.rayHitsHorizontal(origin: SIMD3(0, 1, 0), direction: SIMD3(0, 1, 0), planeY: 0) == nil)
    }

    @Test("Dikey doğru üzerinde ışına en yakın nokta = yükseklik")
    func dikeyEnYakin() throws {
        // 3. köşe (0,0,0); kamera (0, 0.5, 1)'de, (0, 0.3, 0) noktasına bakıyor → üst köşe 30 cm
        let o = SIMD3<Float>(0, 0.5, 1)
        let d = simd_normalize(SIMD3<Float>(0, 0.3, 0) - o)
        let q = try #require(Geometry.closestOnVertical(through: SIMD3(0, 0, 0), rayOrigin: o, rayDirection: d))
        #expect(abs(q.y - 0.3) < 1e-4 && abs(q.x) < 1e-6 && abs(q.z) < 1e-6)
    }
}

