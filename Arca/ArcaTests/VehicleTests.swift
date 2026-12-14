//
//  VehicleTests.swift
//  ArcaTests
//
//  H5: araç veritabanı ve bagaj ölçüm geometrisi testleri.
//

import Foundation
import Testing
import simd
@testable import Arca

@MainActor
struct VehicleDatabaseTests {

    @Test("Veritabanı uygulamaya gömülü ve en az 20 model içeriyor (H5)")
    func enAz20() {
        let db = VehicleDatabase.shared
        #expect(db.loadError == nil)
        #expect(db.vehicles.count >= 20)
    }

    @Test("Kimlikler benzersiz, her kaydın kaynağı ve geçerli ölçüleri var")
    func kayitlarGecerli() {
        let vs = VehicleDatabase.shared.vehicles
        #expect(Set(vs.map(\.id)).count == vs.count)
        for v in vs {
            #expect(v.kaynakURL.hasPrefix("https://"), "\(v.id)")
            #expect((80...140).contains(v.genislikDar), "\(v.id)")
            #expect((40...160).contains(v.uzunluk), "\(v.id)")
            #expect((30...100).contains(v.yukseklik), "\(v.id)")
        }
    }

    @Test("Araç → bagaj şekli: en dar genişlik, taban uzunluğu, yükseklik")
    func bagajSekli() throws {
        let v = try #require(VehicleDatabase.shared.find("renault-clio-4"))
        #expect(v.shape == TrunkShape(name: "Renault Clio IV", W: 101.1, D: 64.9, H: 55.8, top: "shelf"))
    }

    @Test("En geniş yer biliniyorsa yan cepler: bagaj o genişlikte, iki yanda davlumbaz engeli")
    func yanCepler() throws {
        let v = try #require(VehicleDatabase.shared.find("polestar-2") ?? VehicleDatabase.shared.vehicles.first {
            ($0.genislikMax ?? 0) > $0.genislikDar + 2 })
        let s = v.shape
        let mx = try #require(v.genislikMax)
        #expect(s.W == mx)
        #expect(s.obstacles.count == 2)
        #expect(abs(s.obstacles[0].dx - (mx - v.genislikDar) / 2) < 1e-9)
    }

    @Test("Bagajın üstü kasa tipine göre: sedan kapak, katalogdaki ağza kadar ölçülmüş SUV raflı")
    func bagajUstu() throws {
        let sedan = try #require(VehicleDatabase.shared.vehicles.first { $0.kasa == "sedan" })
        #expect(sedan.topStyle == "lid")
        let duster = try #require(VehicleDatabase.shared.find("dacia-duster-3"))
        #expect(duster.topStyle == "shelf")
    }

    @Test("Arama: marka ve kasa tipine göre, büyük/küçük harf duyarsız")
    func arama() {
        let db = VehicleDatabase.shared
        #expect(db.search("volvo").allSatisfy { $0.marka == "Volvo" })
        #expect(!db.search("VOLVO").isEmpty)
        #expect(db.search("suv").allSatisfy { $0.kasa == "suv" })
        #expect(db.search("").count == db.vehicles.count)
        #expect(db.search("olmayan marka xyz").isEmpty)
    }
}

struct TrunkGeometryTests {

    @Test("5 noktadan bagaj: 100 cm genişlik, 80 cm uzunluk, 45 cm yükseklik")
    func bagajOlcusu() {
        // ARKit: y yukarı. Taban y = 0 (küçük gürültüyle), eşik 3 cm yüksekte.
        let d = Geometry.trunkDimensions(
            leftWall: SIMD3(0, 0.01, 0.40), rightWall: SIMD3(1.00, -0.01, 0.40),
            seatBase: SIMD3(0.5, 0, 0), sill: SIMD3(0.5, 0.03, 0.80),
            top: SIMD3(0.5, 0.45, 0.3))
        #expect(abs(d.genislik - 100) < 0.01)
        #expect(abs(d.uzunluk - 80) < 0.01)
        #expect(abs(d.yukseklik - 45) < 0.01)    // eşiğin 3 cm'i yüksekliği bozmaz
    }

    @Test("Makul olmayan ölçü uyarı verir")
    func uyari() {
        #expect(Geometry.trunkWarnings(TrunkDimensions(genislik: 100, uzunluk: 80, yukseklik: 45)).isEmpty)
        #expect(Geometry.trunkWarnings(TrunkDimensions(genislik: 10, uzunluk: 80, yukseklik: 45)).count == 1)
    }
}
