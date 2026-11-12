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
        let a = SIMD3<Float>(0, 0, 0)
        let b = SIMD3<Float>(0.3, 0.4, 0)
        #expect(abs(Geometry.distanceCM(a, b) - 50) < 0.01)
    }

    @Test("Üç eksenli uzaklık: 70 cm")
    func ucEksen() {
        let a = SIMD3<Float>(0, 0, 0)
        let b = SIMD3<Float>(0.2, 0.3, 0.6)
        #expect(abs(Geometry.distanceCM(a, b) - 70) < 0.01)
    }
}
