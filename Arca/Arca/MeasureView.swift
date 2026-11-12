//
//  MeasureView.swift
//  Arca
//
//  AR ile iki nokta arası mesafe ölçümü (H1 prototipi, v2).
//

import SwiftUI
import RealityKit
import ARKit
import Combine
import Observation

@Observable
final class MeasureController {
    var message = "Telefonu yüzeyin üzerinde yavaşça sağa-sola gezdirin"
    var surfaceReady = false

    @ObservationIgnored weak var arView: ARView?
    @ObservationIgnored private var points: [SIMD3<Float>] = []
    @ObservationIgnored private var anchors: [AnchorEntity] = []
    @ObservationIgnored private var updateSub: Cancellable?
    @ObservationIgnored private var frameCount = 0

    /// Ekranın ortasındaki noktanın 3B konumunu (metre) bulur.
    /// Önce tanınmış gerçek yüzeyi dener (daha doğru), olmazsa tahmini yüzeyi.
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

    /// Her karede çağrılır: nişangah rengini ve canlı mesafeyi günceller.
    func startUpdates() {
        guard let arView else { return }
        updateSub = arView.scene.subscribe(to: SceneEvents.Update.self) { [weak self] _ in
            self?.onFrame()
        }
    }

    private func onFrame() {
        frameCount += 1
        guard frameCount % 6 == 0 else { return }   // saniyede ~10 kez yeterli
        let p = centerWorldPoint()
        let ready = (p != nil)
        if ready != surfaceReady { surfaceReady = ready }
        if points.count == 1, let p {
            let d = Geometry.distanceCM(points[0], p)
            message = String(format: "≈ %.1f cm — ikinci noktada + tuşuna basın", d)
        }
    }

    func addPointAtCenter() {
        guard let arView else { return }
        guard let p = centerWorldPoint() else {
            message = "Yüzey bulunamadı. Telefonu biraz gezdirin, nişangah yeşil olunca basın."
            return
        }
        if points.count == 2 { clear() }
        points.append(p)

        let marker = ModelEntity(mesh: .generateSphere(radius: 0.004),
                                 materials: [SimpleMaterial(color: .systemYellow, isMetallic: false)])
        let anchor = AnchorEntity(world: p)
        anchor.addChild(marker)
        arView.scene.addAnchor(anchor)
        anchors.append(anchor)

        if points.count == 2 {
            let d = Geometry.distanceCM(points[0], points[1])
            message = String(format: "Mesafe: %.1f cm", d)
        } else {
            message = "İkinci noktaya nişan alın"
        }
    }

    func reset() {
        clear()
        message = "Nişangah yeşilken + tuşuna basın"
    }

    private func clear() {
        anchors.forEach { arView?.scene.removeAnchor($0) }
        anchors.removeAll()
        points.removeAll()
    }
}

struct ARViewContainer: UIViewRepresentable {
    let controller: MeasureController

    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal, .vertical]
        arView.session.run(config)

        // Apple'ın hazır yönlendirme ekranı: yüzey bulunana kadar "telefonu gezdirin" der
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

    var body: some View {
        ZStack {
            ARViewContainer(controller: controller)
                .ignoresSafeArea()

            // Nişangah: yeşil = yüzey bulundu, kırmızı = bulunamadı
            Image(systemName: "plus")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(controller.surfaceReady ? .green : .red)
                .shadow(radius: 2)

            VStack {
                Spacer()
                Text(controller.message)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                HStack(spacing: 24) {
                    Button("Sıfırla") { controller.reset() }
                        .buttonStyle(.bordered)
                    Button {
                        controller.addPointAtCenter()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 56))
                    }
                }
                .padding(.bottom, 30)
            }
            .padding()
        }
    }
}
