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

    /// Işının yatay bir düzlemle (y = planeY) kesiştiği nokta. Işın düzleme doğru (aşağı ya da yukarı) gitmiyorsa nil.
    /// t = (planeY − o.y) / d.y,  P = o + t·d   (t > 0: kameranın önünde)
    static func rayHitsHorizontal(origin o: SIMD3<Float>, direction d: SIMD3<Float>, planeY: Float,
                                  maxDistance: Float = 6) -> SIMD3<Float>? {
        guard abs(d.y) > 0.05 else { return nil }          // düzleme neredeyse paralel
        let t = (planeY - o.y) / d.y
        guard t > 0, t < maxDistance else { return nil }
        return o + t * d
    }

    /// Dikey doğrunun (a noktasından geçen, yukarı bakan) kamera ışınına EN YAKIN noktası.
    /// Yükseklik ölçümünde üst köşeyi yüzey aramadan bulmak için (Apple'ın Ölçü uygulamasındaki gibi).
    /// Doğrular: P(s) = a + s·u (u = yukarı), Q(t) = o + t·d.  w = a − o,
    /// s = (b·e − c·f) / (c − b²)   (b = u·d, c = d·d, e = d·w, f = u·w)
    static func closestOnVertical(through a: SIMD3<Float>, rayOrigin o: SIMD3<Float>,
                                  rayDirection d: SIMD3<Float>) -> SIMD3<Float>? {
        let u = SIMD3<Float>(0, 1, 0)
        let w = a - o
        let b = simd_dot(u, d), c = simd_dot(d, d), e = simd_dot(d, w), f = simd_dot(u, w)
        let denom = c - b * b
        guard denom > 1e-4 else { return nil }             // ışın da dikey: belirsiz
        let s = (b * e - c * f) / denom
        return a + s * u
    }
}
