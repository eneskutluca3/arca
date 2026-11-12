//
//  ArcaTests.swift
//  ArcaTests
//
//  Ölçüm hesaplarının birim testleri (H1 altyapısı).
//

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
