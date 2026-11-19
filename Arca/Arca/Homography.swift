//
//  Homography.swift
//  Arca
//
//  A4 referanslı fotoğrafla ölçüm (projeye ek hedef).
//
//  Fikir: Düzlemdeki noktalar ile fotoğraftaki görüntüleri arasında bir HOMOGRAFİ (3×3 projektif dönüşüm) vardır:
//      [u v w]ᵀ = H · [x y 1]ᵀ ,  (u/w, v/w) = görüntüdeki nokta
//  Gerçek boyutu bilinen bir A4 kâğıdının (210 × 297 mm) 4 köşesi fotoğrafta işaretlenince H bulunur
//  (8 bilinmeyen, her köşe 2 denklem → 4 köşe = 8 denklem). Aynı düzlemdeki (kâğıdın durduğu yüzdeki)
//  her nokta bu dönüşümle milimetreye çevrilir; böylece yüzün kenar uzunlukları ölçülür.
//
//  Varsayımlar (raporda sınırlılık): kâğıt ve ölçülen yüz aynı düzlemde; lens bozulması ihmal edilir
//  (iPhone fotoğrafları bozulma düzeltilmiş olarak kaydedilir); köşeler kullanıcı tarafından işaretlenir.
//

import Foundation
import simd

enum Homography {
    /// 3×3 matris, satır sıralı: [h0 h1 h2; h3 h4 h5; h6 h7 h8], h8 = 1
    typealias Matrix = [Double]

    /// 4 nokta eşlemesinden H (src → dst). Doğrusal sistem A·h = b, kısmi pivotlu Gauss–Jordan ile çözülür.
    /// Sayısal kararlılık için kaynak noktalar önce normalleştirilir (Hartley): ağırlık merkezi 0'a,
    /// ortalama uzaklık √2'ye taşınır; sonuç H = Hn · T.
    static func estimate(from src: [SIMD2<Double>], to dst: [SIMD2<Double>]) -> Matrix? {
        guard src.count == 4, dst.count == 4 else { return nil }
        let c = src.reduce(SIMD2<Double>.zero, +) / 4
        let meanDist = src.map { simd_length($0 - c) }.reduce(0, +) / 4
        guard meanDist > 1e-9 else { return nil }
        let s = 2.0.squareRoot() / meanDist
        let srcN = src.map { ($0 - c) * s }
        let T: Matrix = [s, 0, -s * c.x,
                         0, s, -s * c.y,
                         0, 0, 1]

        // Her eşleme (x, y) → (u, v) iki satır verir:
        //  x·h0 + y·h1 + h2 − u·x·h6 − u·y·h7 = u
        //  x·h3 + y·h4 + h5 − v·x·h6 − v·y·h7 = v
        var A = [[Double]]()
        for i in 0..<4 {
            let x = srcN[i].x, y = srcN[i].y, u = dst[i].x, v = dst[i].y
            A.append([x, y, 1, 0, 0, 0, -u * x, -u * y, u])
            A.append([0, 0, 0, x, y, 1, -v * x, -v * y, v])
        }
        for col in 0..<8 {
            var p = col
            for r in (col + 1)..<8 where abs(A[r][col]) > abs(A[p][col]) { p = r }
            guard abs(A[p][col]) > 1e-12 else { return nil }   // noktalar doğrusal / bozuk
            A.swapAt(col, p)
            let piv = A[col][col]
            for k in col..<9 { A[col][k] /= piv }
            for r in 0..<8 where r != col {
                let f = A[r][col]
                if f != 0 { for k in col..<9 { A[r][k] -= f * A[col][k] } }
            }
        }
        let Hn: Matrix = (0..<8).map { A[$0][8] } + [1]
        return normalized(multiply(Hn, T))
    }

    static func apply(_ H: Matrix, _ p: SIMD2<Double>) -> SIMD2<Double>? {
        let w = H[6] * p.x + H[7] * p.y + H[8]
        guard abs(w) > 1e-12 else { return nil }
        return SIMD2((H[0] * p.x + H[1] * p.y + H[2]) / w,
                     (H[3] * p.x + H[4] * p.y + H[5]) / w)
    }

    static func multiply(_ a: Matrix, _ b: Matrix) -> Matrix {
        var r = Matrix(repeating: 0, count: 9)
        for i in 0..<3 { for j in 0..<3 { for k in 0..<3 { r[3 * i + j] += a[3 * i + k] * b[3 * k + j] } } }
        return r
    }

    private static func normalized(_ m: Matrix) -> Matrix {
        abs(m[8]) > 1e-12 ? m.map { $0 / m[8] } : m
    }
}

/// A4 kâğıdıyla bir yüzün ölçülmesi
enum A4Measure {
    static let shortMM = 210.0
    static let longMM = 297.0

    /// Dörtgen köşelerini görüntüde saat yönünde sıralar (y aşağı): sol-üst, sağ-üst, sağ-alt, sol-alt.
    /// Kullanıcı köşelere hangi sırayla dokunursa dokunsun aynı sonuç çıkar.
    static func ordered(_ pts: [SIMD2<Double>]) -> [SIMD2<Double>] {
        guard pts.count == 4 else { return pts }
        let c = pts.reduce(SIMD2<Double>.zero, +) / 4
        let s = pts.sorted { atan2($0.y - c.y, $0.x - c.x) < atan2($1.y - c.y, $1.x - c.x) }
        let i = s.indices.min { s[$0].x + s[$0].y < s[$1].x + s[$1].y }!
        return Array(s[i...] + s[..<i])
    }

    /// Sıralı dörtgen dışbükey mi? (İç içe geçmiş / yanlış işaretlenmiş köşeleri yakalar)
    static func isConvex(_ q: [SIMD2<Double>]) -> Bool {
        guard q.count == 4 else { return false }
        var sign = 0.0
        for i in 0..<4 {
            let a = q[i], b = q[(i + 1) % 4], c = q[(i + 2) % 4]
            let cross = (b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x)
            guard abs(cross) > 1e-9 else { return false }
            if sign == 0 { sign = cross } else if (sign > 0) != (cross > 0) { return false }
        }
        return true
    }

    /// Kamera bilgisi: odak uzaklığı (piksel) ve görüntü merkezi. Fotoğrafın EXIF'indeki
    /// 35 mm eşdeğer odak uzaklığından:  f_px = f35 / 36 · (uzun kenar, piksel).
    struct Camera: Equatable {
        var focalPx: Double
        var center: SIMD2<Double>

        static func fromEXIF(focal35mm: Double, imageSize: SIMD2<Double>) -> Camera {
            Camera(focalPx: focal35mm / 36 * max(imageSize.x, imageSize.y), center: imageSize / 2)
        }
    }

    /// Kâğıdın GERÇEK (yatay kenar / dikey kenar) oranı.
    /// Birim kare → görüntü homografisi H = K·[s₁r₁  s₂r₂  t] (r₁, r₂ birim dönme vektörleri) olduğundan
    /// |K⁻¹h₁| / |K⁻¹h₂| = s₁ / s₂ = kâğıdın gerçek en/boy oranı. A4 için 1,414 ya da 0,707 çıkmalı.
    static func paperAspect(_ corners: [SIMD2<Double>], camera: Camera) -> Double? {
        let q = ordered(corners)
        guard isConvex(q),
              let H = Homography.estimate(from: [SIMD2(0, 0), SIMD2(1, 0), SIMD2(1, 1), SIMD2(0, 1)], to: q)
        else { return nil }
        func kInv(_ x: Double, _ y: Double, _ z: Double) -> SIMD3<Double> {
            SIMD3((x - camera.center.x * z) / camera.focalPx, (y - camera.center.y * z) / camera.focalPx, z)
        }
        let r1 = kInv(H[0], H[3], H[6]), r2 = kInv(H[1], H[4], H[7])
        let n2 = simd_length(r2)
        return n2 > 1e-12 ? simd_length(r1) / n2 : nil
    }

    /// Ölçülen oranın A4 oranından (√2) sapması (0 = mükemmel). %10'u aşarsa köşeler yanlış işaretlenmiş olabilir.
    static func aspectError(_ aspect: Double) -> Double {
        abs(max(aspect, 1 / aspect) / 2.0.squareRoot() - 1)
    }

    /// Kâğıdın 4 köşesinden görüntü → düzlem (mm) homografisi.
    /// Kâğıdın yönü (dik/yatay): kamera bilgisi varsa gerçek en/boy oranından (her açıda doğru);
    /// yoksa fotoğrafta uzun görünen kenar çiftinden (çok eğik çekimde yanılabilir).
    /// `flip` seçilen yönü tersine çevirir (ekranda "kâğıt yönünü çevir").
    static func paperHomography(_ corners: [SIMD2<Double>], flip: Bool = false,
                                camera: Camera? = nil) -> Homography.Matrix? {
        let q = ordered(corners)
        guard isConvex(q) else { return nil }
        var landscape: Bool
        if let camera, let asp = paperAspect(q, camera: camera) {
            landscape = asp > 1
        } else {
            let horiz = simd_length(q[1] - q[0]) + simd_length(q[2] - q[3])
            let vert = simd_length(q[2] - q[1]) + simd_length(q[3] - q[0])
            landscape = horiz >= vert
        }
        if flip { landscape.toggle() }
        let w = landscape ? longMM : shortMM, h = landscape ? shortMM : longMM
        return Homography.estimate(from: q, to: [SIMD2(0, 0), SIMD2(w, 0), SIMD2(w, h), SIMD2(0, h)])
    }

    /// Yüzün iki kenar uzunluğu (cm): karşılıklı kenarların ortalaması.
    static func faceSides(_ H: Homography.Matrix, _ faceCorners: [SIMD2<Double>]) -> (a: Double, b: Double)? {
        let q = ordered(faceCorners)
        guard isConvex(q) else { return nil }
        let m = q.compactMap { Homography.apply(H, $0) }
        guard m.count == 4 else { return nil }
        let a = (simd_length(m[1] - m[0]) + simd_length(m[2] - m[3])) / 2 / 10
        let b = (simd_length(m[2] - m[1]) + simd_length(m[3] - m[0])) / 2 / 10
        return (a, b)
    }

    /// Üst yüz (en × boy) ve isteğe bağlı ön/yan yüzden kutu ölçüleri.
    /// Ön yüzün kenarlarından biri üst yüzle ORTAK kenardır (en ya da boya en yakın olan);
    /// diğeri yüksekliktir.
    static func box(top: (a: Double, b: Double), side: (a: Double, b: Double)?) -> BoxDimensions {
        let en = max(top.a, top.b), boy = min(top.a, top.b)
        var h = 0.0
        if let s = side {
            func err(_ x: Double) -> Double { min(abs(x - en), abs(x - boy)) }
            h = err(s.a) <= err(s.b) ? s.b : s.a
        }
        return BoxDimensions(en: Float(en), boy: Float(boy), yukseklik: Float(h))
    }
}
