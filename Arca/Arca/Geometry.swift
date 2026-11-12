//
//  Geometry.swift
//  Arca
//
//  Ölçüm için geometri hesapları.
//  ARKit dünya koordinatları metre cinsindendir ve y ekseni yerçekimine
//  göre YUKARI bakar. Bu yüzden zemin yataydır ve yükseklik = y farkıdır.
//

import simd

/// Bir kutunun ölçüleri (santimetre)
struct BoxDimensions: Equatable {
    var en: Float
    var boy: Float
    var yukseklik: Float
}

enum Geometry {
    /// İki 3B nokta arasındaki Öklid uzaklığı (cm).
    /// d = √(Δx² + Δy² + Δz²) · 100
    static func distanceCM(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> Float {
        simd_distance(a, b) * 100
    }

    /// İki nokta arasındaki YATAY uzaklık (cm): y farkı yok sayılır.
    /// d = √(Δx² + Δz²) · 100
    /// Alt köşeler zemindeyken küçük y gürültüsünün ene/boya karışmasını önler.
    static func horizontalDistanceCM(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> Float {
        simd_length(SIMD2<Float>(b.x - a.x, b.z - a.z)) * 100
    }

    /// Üst noktanın, alt noktaların ortalama yüksekliğine göre yüksekliği (cm).
    /// h = (y_üst − ortalama(y_alt)) · 100
    static func heightAboveCM(_ top: SIMD3<Float>, base: [SIMD3<Float>]) -> Float {
        guard !base.isEmpty else { return 0 }
        let meanY = base.map(\.y).reduce(0, +) / Float(base.count)
        return (top.y - meanY) * 100
    }

    /// 3 alt köşe + 1 üst köşeden kutu ölçüleri.
    /// en = |P1P2| (yatay), boy = |P2P3| (yatay), yükseklik = P4'ün zemine uzaklığı
    static func boxDimensions(_ p1: SIMD3<Float>, _ p2: SIMD3<Float>,
                              _ p3: SIMD3<Float>, top p4: SIMD3<Float>) -> BoxDimensions {
        BoxDimensions(en: horizontalDistanceCM(p1, p2),
                      boy: horizontalDistanceCM(p2, p3),
                      yukseklik: heightAboveCM(p4, base: [p1, p2, p3]))
    }
}
