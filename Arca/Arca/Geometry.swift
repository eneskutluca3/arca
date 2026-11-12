//
//  Geometry.swift
//  Arca
//
//  Ölçüm için geometri hesapları.
//

import simd

enum Geometry {
    /// İki 3B nokta arasındaki Öklid uzaklığını santimetre olarak verir.
    /// ARKit koordinatları metre cinsindendir, bu yüzden 100 ile çarpıyoruz.
    static func distanceCM(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> Float {
        simd_distance(a, b) * 100
    }
}
