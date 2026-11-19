//
//  HomographyTests.swift
//  ArcaTests
//
//  A4 referanslı fotoğrafla ölçüm: homografi matematiği.
//

import Foundation
import Testing
import simd
@testable import Arca

struct HomographyTests {

    /// Düzlem (mm) → görüntü (piksel) için perspektifli, bilinen bir dönüşüm (eğik çekilmiş fotoğraf gibi)
    static let Htrue: Homography.Matrix = [1.6, 0.3, 600,
                                          0.05, 1.6, 500,
                                          0.0002, 0.0005, 1]

    static func project(_ p: SIMD2<Double>) -> SIMD2<Double> { Homography.apply(Htrue, p)! }

    @Test("Birim eşleme: noktalar yerinde kalır")
    func birim() throws {
        let q: [SIMD2<Double>] = [SIMD2(0, 0), SIMD2(10, 0), SIMD2(10, 10), SIMD2(0, 10)]
        let H = try #require(Homography.estimate(from: q, to: q))
        let p = try #require(Homography.apply(H, SIMD2(3, 7)))
        #expect(simd_length(p - SIMD2(3, 7)) < 1e-9)
    }

    @Test("Bilinen perspektif dönüşüm 4 noktadan geri bulunur")
    func geriBulma() throws {
        let src: [SIMD2<Double>] = [SIMD2(0, 0), SIMD2(210, 0), SIMD2(210, 297), SIMD2(0, 297)]
        let dst = src.map(Self.project)
        let H = try #require(Homography.estimate(from: src, to: dst))
        for i in 0..<9 { #expect(abs(H[i] - Self.Htrue[i]) < 1e-6 * max(1, abs(Self.Htrue[i]))) }
    }

    @Test("Eğik fotoğrafta A4 ile 40 × 30 cm'lik yüz ölçülür")
    func a4IleOlcum() throws {
        let paper = [SIMD2<Double>(0, 0), SIMD2(210, 0), SIMD2(210, 297), SIMD2(0, 297)].map(Self.project)
        // Yüz kâğıttan büyük ve kâğıt yüzün içinde: köşeler (−100, −50) … (300, 250) mm
        let face = [SIMD2<Double>(-100, -50), SIMD2(300, -50), SIMD2(300, 250), SIMD2(-100, 250)].map(Self.project)
        let H = try #require(A4Measure.paperHomography(paper.shuffled()))
        let s = try #require(A4Measure.faceSides(H, face.shuffled()))
        #expect(abs(s.a - 40) < 0.01)
        #expect(abs(s.b - 30) < 0.01)
    }

    @Test("Kâğıt yönü yanlış tahmin edilirse 'çevir' düzeltir")
    func yonCevirme() throws {
        // x yönünde çok gerilmiş görüntü: dik duran A4 fotoğrafta yatay görünür
        let Hs: Homography.Matrix = [2.4, 0, 100, 0, 1.2, 100, 0, 0, 1]
        let pr = { (p: SIMD2<Double>) in Homography.apply(Hs, p)! }
        let paper = [SIMD2<Double>(0, 0), SIMD2(210, 0), SIMD2(210, 297), SIMD2(0, 297)].map(pr)
        let face = [SIMD2<Double>(0, 0), SIMD2(400, 0), SIMD2(400, 300), SIMD2(0, 300)].map(pr)
        let H1 = try #require(A4Measure.paperHomography(paper))
        let yanlis = try #require(A4Measure.faceSides(H1, face))
        #expect(abs(yanlis.a - 40) > 5)                     // yön yanlış → ölçü yanlış
        let H2 = try #require(A4Measure.paperHomography(paper, flip: true))
        let dogru = try #require(A4Measure.faceSides(H2, face))
        #expect(abs(dogru.a - 40) < 0.01)
        #expect(abs(dogru.b - 30) < 0.01)
    }

    /// Gerçek kamera: K·[r1 r2 t], düzlem normaline göre `aci` derece eğik (benzetimdekiyle aynı model)
    static func cameraH(_ aci: Double, f: Double = 2934, dist: Double = 900) -> Homography.Matrix {
        let a = aci * .pi / 180
        let r1 = SIMD3<Double>(1, 0, 0), r2 = SIMD3<Double>(0, cos(a), sin(a)), t = SIMD3<Double>(0, 0, dist)
        let K: [Double] = [f, 0, 2016, 0, f, 1512, 0, 0, 1]
        func k(_ v: SIMD3<Double>) -> SIMD3<Double> {
            SIMD3(K[0] * v.x + K[2] * v.z, K[4] * v.y + K[5] * v.z, v.z)
        }
        let c1 = k(r1), c2 = k(r2), c3 = k(t)
        return [c1.x, c2.x, c3.x, c1.y, c2.y, c3.y, c1.z, c2.z, c3.z].map { $0 / c3.z }
    }

    @Test("60° eğik çekim: kamera bilgisiyle kâğıt yönü doğru bulunur, oran √2 çıkar")
    func kameraIleYon() throws {
        let H = Self.cameraH(60)
        let pr = { (p: SIMD2<Double>) in Homography.apply(H, p)! }
        let paper = [SIMD2<Double>(-105, -148.5), SIMD2(105, -148.5), SIMD2(105, 148.5), SIMD2(-105, 148.5)].map(pr)
        let face = [SIMD2<Double>(-250, -200), SIMD2(250, -200), SIMD2(250, 200), SIMD2(-250, 200)].map(pr)
        let cam = A4Measure.Camera(focalPx: 2934, center: SIMD2(2016, 1512))

        let asp = try #require(A4Measure.paperAspect(paper, camera: cam))
        #expect(abs(asp - 210.0 / 297.0) < 1e-6)                 // dik duran A4
        #expect(A4Measure.aspectError(asp) < 1e-3)               // A4 tam √2 değil: 297/210 = 1,41429

        // Kamera bilgisi olmadan görünen kenarlar yanıltır …
        let Hg = try #require(A4Measure.paperHomography(paper))
        let tahmin = try #require(A4Measure.faceSides(Hg, face))
        #expect(abs(tahmin.a - 50) > 5)
        // … kamera bilgisiyle doğru: 50 × 40 cm
        let Hc = try #require(A4Measure.paperHomography(paper, camera: cam))
        let s = try #require(A4Measure.faceSides(Hc, face))
        #expect(abs(s.a - 50) < 0.01)
        #expect(abs(s.b - 40) < 0.01)
    }

    @Test("EXIF'ten odak uzaklığı: 26 mm eşdeğer, 4032 px → ≈ 2912 px")
    func exif() {
        let c = A4Measure.Camera.fromEXIF(focal35mm: 26, imageSize: SIMD2(4032, 3024))
        #expect(abs(c.focalPx - 2912) < 0.5)
        #expect(c.center == SIMD2(2016, 1512))
    }

    @Test("Köşeler hangi sırayla işaretlenirse işaretlensin sol-üstten saat yönünde sıralanır")
    func siralama() {
        let tl = SIMD2<Double>(10, 10), tr = SIMD2<Double>(100, 15), br = SIMD2<Double>(95, 80), bl = SIMD2<Double>(5, 90)
        #expect(A4Measure.ordered([br, tl, bl, tr]) == [tl, tr, br, bl])
    }

    @Test("Yanlış işaretlenmiş (dışbükey olmayan) dörtgen reddedilir")
    func disbukey() {
        let q: [SIMD2<Double>] = [SIMD2(0, 0), SIMD2(100, 0), SIMD2(50, 20), SIMD2(0, 100)]   // bir köşe içeri göçük
        #expect(!A4Measure.isConvex(q))
        #expect(A4Measure.paperHomography(q) == nil)
    }

    @Test("Üst yüz + ön yüz: ortak kenar bulunur, diğeri yükseklik olur")
    func kutu() {
        let d = A4Measure.box(top: (a: 40.2, b: 59.6), side: (a: 25.1, b: 60.3))
        #expect(d.en == Float(59.6))
        #expect(d.boy == Float(40.2))
        #expect(d.yukseklik == Float(25.1))
        #expect(A4Measure.box(top: (a: 30, b: 20), side: nil).yukseklik == 0)
    }
}

@MainActor
struct A4ExportTests {
    @Test("A4 ile ölçülen eşya H1 verisine 'a4_fotograf' notuyla girer")
    func a4Csv() {
        let s = ItemStore(filename: "test_\(UUID().uuidString).json")
        s.add(PackItem(name: "Kutu", en: 40, boy: 30, yukseklik: 20, source: .a4))
        s.add(PackItem(name: "Kutu", en: 40.4, boy: 30, yukseklik: 20, source: .ar))
        let lines = s.h1CSV().split(separator: "\n").map(String.init)
        #expect(lines.count == 1 + 6)
        #expect(lines[1].hasSuffix(",a4_fotograf"))
        #expect(lines[4].hasSuffix(","))           // AR satırında not boş
    }
}
