//
//  TrunkMeasureView.swift
//  Arca
//
//  H5 (2. kısım): Kullanıcının kendi bagajını kamerayla ölçmesi — eşya ölçümüyle AYNI yöntem
//  (ekran ortasından ışın izleme, ARKit dünya koordinatları).
//
//  5 nokta:
//   1–2  tabanın en dar yeri: sol ve sağ davlumbazın (ya da yan duvarın) iç yüzü, tabana yakın  → GENİŞLİK
//   3    koltuk sırtlığının dibi (taban ortası)                                                → UZUNLUK
//   4    tabanın bagaj ağzı tarafındaki ucu (eşiğin iç kenarı)                                  ↗
//   5    bagaj rafının alt yüzü (raf yoksa bagaj ağzının üst kenarı)                            → YÜKSEKLİK
//   6–7  (isteğe bağlı, 9.12) EN GENİŞ yer: davlumbazın önünde ya da arkasında sol ve sağ duvar  → yan cepler
//

import SwiftUI
import RealityKit
import ARKit
import Combine
import Observation
import simd

/// Bagaj iç ölçüleri (cm)
struct TrunkDimensions: Equatable {
    var genislik: Float
    var uzunluk: Float
    var yukseklik: Float
    var genislikMax: Float? = nil     // isteğe bağlı: en geniş yer (yan cepler)
}

extension Geometry {
    /// genişlik = |P1P2| (yatay), uzunluk = |P3P4| (yatay),
    /// yükseklik = P5'in taban noktalarının (P1, P2, P3) ortalama yüksekliğine göre farkı.
    /// P4 (eşik) çoğu araçta tabandan biraz yüksek olduğu için yükseklik tabanına katılmaz.
    static func trunkDimensions(leftWall p1: SIMD3<Float>, rightWall p2: SIMD3<Float>,
                                seatBase p3: SIMD3<Float>, sill p4: SIMD3<Float>,
                                top p5: SIMD3<Float>) -> TrunkDimensions {
        TrunkDimensions(genislik: horizontalDistanceCM(p1, p2),
                        uzunluk: horizontalDistanceCM(p3, p4),
                        yukseklik: heightAboveCM(p5, base: [p1, p2, p3]))
    }

    /// Ölçünün binek araç bagajı için makul olup olmadığı (veritabanıyla aynı aralıklar).
    /// Makul değilse kullanıcı uyarılır (yine de kaydedebilir).
    static func trunkWarnings(_ d: TrunkDimensions) -> [String] {
        var w: [String] = []
        if !(80...140).contains(d.genislik) { w.append("Genişlik beklenen aralığın (80-140 cm) dışında.") }
        if !(40...160).contains(d.uzunluk) { w.append("Uzunluk beklenen aralığın (40-160 cm) dışında.") }
        if !(30...100).contains(d.yukseklik) { w.append("Yükseklik beklenen aralığın (30-100 cm) dışında.") }
        return w
    }
}

@Observable
final class TrunkMeasureController: ARPointPicking {
    static let prompts = [
        "1/5 · Tabanın EN DAR yeri: SOL davlumbazın (ya da duvarın) iç yüzü, tabana yakın",
        "2/5 · Aynı hizada SAĞ davlumbazın iç yüzü (GENİŞLİK)",
        "3/5 · Arka koltuk sırtlığının DİBİ, tabanın ortası",
        "4/5 · Tabanın bagaj ağzı tarafındaki UCU (UZUNLUK)",
        "5/5 · Bagaj rafının ALT yüzü - raf yoksa bagaj ağzının üst kenarı (YÜKSEKLİK)",
        "En geniş yer (1/2) · Davlumbazın önünde ya da arkasında SOL duvarın iç yüzü, tabana yakın",
        "En geniş yer (2/2) · Aynı hizada SAĞ duvarın iç yüzü"
    ]

    var message = TrunkMeasureController.prompts[0]
    var live = ""
    var surfaceReady = false
    var result: TrunkDimensions?
    /// 5 nokta bitti, isteğe bağlı en geniş yer ölçülüyor
    var measuringWidest = false
    var picking: Bool { result == nil || measuringWidest }

    @ObservationIgnored weak var arView: ARView?
    @ObservationIgnored private var points: [SIMD3<Float>] = []
    @ObservationIgnored private var anchors: [AnchorEntity] = []
    @ObservationIgnored private var updateSub: Cancellable?
    @ObservationIgnored private var frameCount = 0

    func centerWorldPoint() -> SIMD3<Float>? {
        guard let arView else { return nil }
        let center = CGPoint(x: arView.bounds.midX, y: arView.bounds.midY)
        for target in [ARRaycastQuery.Target.existingPlaneGeometry, .estimatedPlane] {
            if let r = arView.raycast(from: center, allowing: target, alignment: .any).first {
                let c = r.worldTransform.columns.3
                return SIMD3<Float>(c.x, c.y, c.z)
            }
        }
        return nil
    }

    func startUpdates() {
        guard let arView else { return }
        updateSub = arView.scene.subscribe(to: SceneEvents.Update.self) { [weak self] _ in
            self?.onFrame()
        }
    }

    private func onFrame() {
        frameCount += 1
        guard frameCount % 6 == 0 else { return }
        let p = centerWorldPoint()
        if (p != nil) != surfaceReady { surfaceReady = (p != nil) }
        guard let p, picking else { return }
        switch points.count {
        case 1: live = String(format: "genişlik ≈ %.1f cm", locale: .tr, Geometry.horizontalDistanceCM(points[0], p))
        case 6: live = String(format: "en geniş ≈ %.1f cm", locale: .tr, Geometry.horizontalDistanceCM(points[5], p))
        case 3: live = String(format: "uzunluk ≈ %.1f cm", locale: .tr, Geometry.horizontalDistanceCM(points[2], p))
        case 4: live = String(format: "yükseklik ≈ %.1f cm", locale: .tr, Geometry.heightAboveCM(p, base: Array(points[0...2])))
        default: live = ""
        }
    }

    /// İsteğe bağlı: en geniş yeri de ölç (yan cepler)
    func startWidest() {
        guard result != nil, points.count == 5 else { return }
        measuringWidest = true
        message = Self.prompts[5]
    }

    func addPointAtCenter() {
        guard let arView, picking else { return }
        guard let p = centerWorldPoint() else {
            message = "Yüzey bulunamadı. Telefonu biraz gezdirin, nişangah yeşil olunca basın."
            return
        }
        points.append(p)
        if points.count < 5 { Haptics.point() }
        let colors: [UIColor] = [.systemYellow, .systemYellow, .systemOrange, .systemOrange, .systemBlue, .systemGreen, .systemGreen]
        let marker = ModelEntity(mesh: .generateSphere(radius: 0.006),
                                 materials: [SimpleMaterial(color: colors[points.count - 1], isMetallic: false)])
        let anchor = AnchorEntity(world: p)
        anchor.addChild(marker)
        arView.scene.addAnchor(anchor.shadowless())
        anchors.append(anchor)

        if points.count == 5 {
            result = Geometry.trunkDimensions(leftWall: points[0], rightWall: points[1],
                                              seatBase: points[2], sill: points[3], top: points[4])
            message = "Ölçüm tamamlandı"
            Haptics.success()
            live = ""
        } else if points.count == 7 {
            let w = Geometry.horizontalDistanceCM(points[5], points[6])
            // en geniş yer en dar yerden küçük olamaz; küçükse ölçü hatalıdır, yok sayılır
            result?.genislikMax = (w > (result?.genislik ?? 0) + 1) ? w : nil
            measuringWidest = false
            message = result?.genislikMax == nil ? "En geniş yer, en dar yerden büyük çıkmadı; yok sayıldı." : "Ölçüm tamamlandı"
            live = ""
        } else {
            message = Self.prompts[points.count]
        }
    }

    func undo() {
        guard !points.isEmpty else { return }
        if measuringWidest && points.count == 5 {          // en geniş yer ölçümünden vazgeç
            measuringWidest = false
            message = "Ölçüm tamamlandı"
            live = ""
            return
        }
        if points.count > 5 {
            points.removeLast()
            if let a = anchors.popLast() { arView?.scene.removeAnchor(a) }
            if points.count == 6 { measuringWidest = true }
            result?.genislikMax = nil
            message = Self.prompts[points.count]
            live = ""
            return
        }
        result = nil
        points.removeLast()
        if let a = anchors.popLast() { arView?.scene.removeAnchor(a) }
        message = Self.prompts[points.count]
        live = ""
    }

    func reset() {
        anchors.forEach { arView?.scene.removeAnchor($0) }
        anchors.removeAll()
        points.removeAll()
        result = nil
        measuringWidest = false
        live = ""
        message = Self.prompts[0]
    }
}

struct TrunkMeasureView: View {
    @State private var controller = TrunkMeasureController()
    let onComplete: (TrunkDimensions) -> Void
    let onCancel: () -> Void

    var body: some View {
        ZStack {
            ARViewContainer(controller: controller)
                .ignoresSafeArea()

            if controller.picking {
                Image(systemName: "plus")
                    .font(.system(size: 34, weight: .light))
                    .foregroundStyle(controller.surfaceReady ? Brand.success : .red)
                    .shadow(radius: 2)
            }

            VStack(spacing: 12) {
                HStack {
                    Spacer()
                    Button(action: onCancel) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 32))
                            .symbolRenderingMode(.hierarchical)
                    }
                }
                Spacer()

                if let r = controller.result, !controller.measuringWidest {
                    resultCard(r)
                } else {
                    VStack(spacing: 6) {
                        Text(controller.message)
                            .font(.headline)
                            .multilineTextAlignment(.center)
                        if !controller.live.isEmpty {
                            Text(controller.live).font(.title3.monospacedDigit())
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
                }

                HStack(spacing: 20) {
                    Button("Geri al") { controller.undo() }.buttonStyle(.bordered)
                    if controller.picking {
                        Button {
                            controller.addPointAtCenter()
                        } label: {
                            Image(systemName: "plus.circle.fill").font(.system(size: 60))
                        }
                    }
                    Button("Sıfırla") { controller.reset() }.buttonStyle(.bordered)
                }
                .padding(.bottom, 24)
            }
            .padding()
        }
    }

    private func resultCard(_ r: TrunkDimensions) -> some View {
        VStack(spacing: 10) {
            Text("Bagaj ölçüleri").font(.headline)
            HStack(spacing: 20) {
                dim("Genişlik", r.genislik)
                dim("Uzunluk", r.uzunluk)
                dim("Yükseklik", r.yukseklik)
                if let mx = r.genislikMax { dim("En geniş", mx) }
            }
            ForEach(Geometry.trunkWarnings(r), id: \.self) { w in
                Label(w, systemImage: "exclamationmark.triangle")
                    .font(.caption).foregroundStyle(Brand.warning)
            }
            Button {
                onComplete(r)
            } label: {
                Label("Bu ölçüleri kullan", systemImage: "checkmark.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Brand.greenDeep)                       // ana eylem düğmeleri hep su yeşili
            .foregroundStyle(Brand.onAction)
            if r.genislikMax == nil {
                Button {
                    controller.startWidest()
                } label: {
                    Label("En geniş yeri de ölç (yan cepler, isteğe bağlı)", systemImage: "arrow.left.and.right")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    private func dim(_ title: String, _ value: Float) -> some View {
        VStack {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(String(format: "%.1f cm", locale: .tr, value)).font(.title3.monospacedDigit().bold())
        }
    }
}
