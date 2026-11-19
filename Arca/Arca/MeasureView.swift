//
//  MeasureView.swift
//  Arca
//
//  AR ile kutu ölçümü: 3 alt köşe + 1 üst köşe → en, boy, yükseklik (H1, v3).
//

import SwiftUI
import RealityKit
import ARKit
import Combine
import Observation

@Observable
final class MeasureController {
    static let prompts = [
        "1/4 · Kutunun zemine değen bir ALT köşesine nişan alıp + tuşuna basın",
        "2/4 · Aynı kenarın diğer ALT köşesi (EN)",
        "3/4 · Bitişik kenarın ALT köşesi (BOY)",
        "4/4 · Son köşenin tam ÜSTÜNDEKİ üst köşe (YÜKSEKLİK)"
    ]

    var message = MeasureController.prompts[0]
    var live = ""
    var surfaceReady = false
    var result: BoxDimensions?

    @ObservationIgnored weak var arView: ARView?
    @ObservationIgnored private var points: [SIMD3<Float>] = []
    @ObservationIgnored private var anchors: [AnchorEntity] = []
    @ObservationIgnored private var updateSub: Cancellable?
    @ObservationIgnored private var frameCount = 0

    /// Ekranın ortasındaki noktanın 3B konumu (metre).
    /// Önce tanınmış gerçek yüzey (daha doğru), olmazsa tahmini yüzey.
    func centerWorldPoint() -> SIMD3<Float>? {
        guard let arView else { return nil }
        let center = CGPoint(x: arView.bounds.midX, y: arView.bounds.midY)
        let targets: [ARRaycastQuery.Target] = [.existingPlaneGeometry, .estimatedPlane]
        for target in targets {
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

    /// Saniyede ~10 kez: nişangah rengi ve canlı ölçü önizlemesi
    private func onFrame() {
        frameCount += 1
        guard frameCount % 6 == 0 else { return }
        let p = centerWorldPoint()
        let ready = (p != nil)
        if ready != surfaceReady { surfaceReady = ready }
        guard let p, result == nil else { return }

        switch points.count {
        case 1: live = String(format: "en ≈ %.1f cm", Geometry.horizontalDistanceCM(points[0], p))
        case 2: live = String(format: "boy ≈ %.1f cm", Geometry.horizontalDistanceCM(points[1], p))
        case 3: live = String(format: "yükseklik ≈ %.1f cm", Geometry.heightAboveCM(p, base: points))
        default: live = ""
        }
    }

    func addPointAtCenter() {
        guard let arView, result == nil else { return }
        guard let p = centerWorldPoint() else {
            message = "Yüzey bulunamadı. Telefonu biraz gezdirin, nişangah yeşil olunca basın."
            return
        }
        points.append(p)

        // Alt köşeler sarı, üst köşe mavi
        let color: UIColor = points.count <= 3 ? .systemYellow : .systemBlue
        let marker = ModelEntity(mesh: .generateSphere(radius: 0.005),
                                 materials: [SimpleMaterial(color: color, isMetallic: false)])
        let anchor = AnchorEntity(world: p)
        anchor.addChild(marker)
        arView.scene.addAnchor(anchor)
        anchors.append(anchor)

        if points.count == 4 {
            result = Geometry.boxDimensions(points[0], points[1], points[2], top: points[3])
            message = "Ölçüm tamamlandı"
            live = ""
        } else {
            message = Self.prompts[points.count]
        }
    }

    /// Son noktayı geri al
    func undo() {
        guard !points.isEmpty else { return }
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
        live = ""
        message = Self.prompts[0]
    }
}

/// AR görünümünü kullanan ölçüm denetleyicileri (eşya ölçümü, bagaj ölçümü)
protocol ARPointPicking: AnyObject {
    var arView: ARView? { get set }
    func startUpdates()
}

extension MeasureController: ARPointPicking {}

struct ARViewContainer: UIViewRepresentable {
    let controller: any ARPointPicking

    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal, .vertical]
        arView.session.run(config)

        // Apple'ın hazır yönlendirme ekranı (yüzey bulunana kadar)
        let coaching = ARCoachingOverlayView()
        coaching.session = arView.session
        coaching.goal = .anyPlane
        coaching.activatesAutomatically = true
        coaching.frame = arView.bounds
        coaching.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        arView.addSubview(coaching)

        controller.arView = arView
        controller.startUpdates()
        return arView
    }

    func updateUIView(_ uiView: ARView, context: Context) {}
}

struct MeasureView: View {
    @State private var controller = MeasureController()
    private let onComplete: ((BoxDimensions) -> Void)?
    private let onCancel: (() -> Void)?

    /// onComplete: ölçüm "Kullan" ile onaylanınca çağrılır. onCancel: "Kapat" ile.
    init(onComplete: ((BoxDimensions) -> Void)? = nil, onCancel: (() -> Void)? = nil) {
        self.onComplete = onComplete
        self.onCancel = onCancel
    }

    var body: some View {
        ZStack {
            ARViewContainer(controller: controller)
                .ignoresSafeArea()

            // Nişangah: yeşil = yüzey bulundu, kırmızı = bulunamadı
            if controller.result == nil {
                Image(systemName: "plus")
                    .font(.system(size: 34, weight: .light))
                    .foregroundStyle(controller.surfaceReady ? .green : .red)
                    .shadow(radius: 2)
            }

            VStack(spacing: 12) {
                if let onCancel {
                    HStack {
                        Spacer()
                        Button {
                            onCancel()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 32))
                                .symbolRenderingMode(.hierarchical)
                        }
                    }
                }
                Spacer()

                if let r = controller.result {
                    resultCard(r)
                } else {
                    VStack(spacing: 6) {
                        Text(controller.message)
                            .font(.headline)
                            .multilineTextAlignment(.center)
                        if !controller.live.isEmpty {
                            Text(controller.live)
                                .font(.title3.monospacedDigit())
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
                }

                HStack(spacing: 20) {
                    Button("Geri al") { controller.undo() }
                        .buttonStyle(.bordered)
                    if controller.result == nil {
                        Button {
                            controller.addPointAtCenter()
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 60))
                        }
                    }
                    Button("Sıfırla") { controller.reset() }
                        .buttonStyle(.bordered)
                }
                .padding(.bottom, 24)
            }
            .padding()
        }
    }

    private func resultCard(_ r: BoxDimensions) -> some View {
        VStack(spacing: 10) {
            Text("Ölçüm sonucu").font(.headline)
            HStack(spacing: 24) {
                dim("En", r.en)
                dim("Boy", r.boy)
                dim("Yükseklik", r.yukseklik)
            }
            if let onComplete {
                Button {
                    onComplete(r)
                } label: {
                    Label("Bu ölçüyü kullan", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    private func dim(_ title: String, _ value: Float) -> some View {
        VStack {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(String(format: "%.1f cm", value)).font(.title3.monospacedDigit().bold())
        }
    }
}
