//
//  ArcaTests.swift
//  ArcaTests
//
//  Ölçüm hesaplarının birim testleri (H1 altyapısı).
//

import Foundation
import Testing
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
