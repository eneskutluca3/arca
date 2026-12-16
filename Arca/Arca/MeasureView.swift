//
//  MeasureView.swift
//  Arca
//
//  AR ile kutu ölçümü: 3 alt köşe + 1 üst köşe → en, boy, yükseklik (H1, v4).
//  v4 (3.12, Enes: "nişangah geç yeşil oluyor, ~10 cm hata"): zemin ilk köşede bir kez bulunur, sonraki alt köşeler
//  kamera ışınının zemin düzlemiyle kesişimi; üst köşe 3. köşeden yükselen dikey doğrunun ışına en yakın noktası
//  (yüzey aranmaz). Son karelerin ortalaması alınır; kılavuz çizgiler ve sonuçta kutunun tel çerçevesi çizilir.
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
        "4/4 · Nişangahı mavi çizgi boyunca yukarı, üst köşeye kaldırın (YÜKSEKLİK)"
    ]
    static let plainFloor = "Zemin çok düz/desensiz, telefon tanıyamıyor. Kutunun yanına gazete, dergi ya da desenli bir örtü koyun."
    static let searching = "Zemin aranıyor: telefonu yavaşça sağa sola gezdirin. Desenli zeminde daha hızlı olur."

    var message = MeasureController.prompts[0]
    var live = ""
    var surfaceReady = false
    var result: BoxDimensions?

    @ObservationIgnored weak var arView: ARView?
    @ObservationIgnored private var points: [SIMD3<Float>] = []
    @ObservationIgnored private var anchors: [AnchorEntity] = []
    @ObservationIgnored private var updateSub: Cancellable?
    @ObservationIgnored private var frameCount = 0
    /// Zeminin yüksekliği (ilk köşede sabitlenir). Sonraki alt köşeler ışının bu düzlemle kesişimidir:
    /// yüzey aramaya gerek kalmaz, nokta titremez (LiDAR'sız telefonlarda asıl hata kaynağı buydu).
    @ObservationIgnored private var floorY: Float?
    /// Son kareler: köşe eklenirken ortalaması alınır (el titremesini yumuşatır)
    @ObservationIgnored private var recent: [SIMD3<Float>] = []
    /// Canlı kılavuz çizgiler: son köşeden nişangaha (sarı) ve yükseklik için dikey çizgi (mavi)
    @ObservationIgnored private var guideAnchor: AnchorEntity?
    @ObservationIgnored private var liveLine: ModelEntity?
    @ObservationIgnored private var verticalLine: ModelEntity?

    private var screenCenter: CGPoint? {
        guard let arView else { return nil }
        return CGPoint(x: arView.bounds.midX, y: arView.bounds.midY)
    }

    /// Kameradan ekranın ortasından geçen ışın (dünya koordinatı)
    private func centerRay() -> (origin: SIMD3<Float>, direction: SIMD3<Float>)? {
        guard let arView, let c = screenCenter, let r = arView.ray(through: c) else { return nil }
        return (r.origin, simd_normalize(r.direction))
    }

    /// Zemin yüksekliğini bul (14.12 düzeltmesi). Eskiden ışının çarptığı İLK yatay düzlem alınıyordu; büyük bir
    /// eşyanın (bavul, koli) üst yüzü de yatay düzlem olarak tanınınca onun sonsuz uzantısı ışına zeminden önce
    /// çarpıyor, zemin olduğundan yüksek sabitleniyor ve en/boy yarıya kadar kısa çıkıyordu. Şimdi:
    ///   1) ARKit'in "zemin" diye sınıflandırdığı düzlemler varsa onların en alçağı,
    ///   2) yoksa ışının çarptığı tüm yatay düzlemlerin ve tanınmış tüm yatay düzlemlerin EN ALÇAĞI
    ///      (zemin, sahnedeki en alçak yatay yüzeydir).
    private func detectFloorY() -> Float? {
        guard let arView, let c = screenCenter, let frame = arView.session.currentFrame else { return nil }
        let camY = frame.camera.transform.columns.3.y
        // Kameranın 0,3–2 m altındaki, en az ~0,1 m² büyüklüğündeki yatay düzlemler (küçük, yanlış düzlemler elenir)
        let planes = frame.anchors.compactMap { $0 as? ARPlaneAnchor }.filter {
            let y = $0.transform.columns.3.y
            return $0.alignment == .horizontal && y < camY - 0.3 && y > camY - 2.0
                && $0.planeExtent.width * $0.planeExtent.height > 0.1
        }
        if let y = planes.filter({ $0.classification == .floor }).map({ $0.transform.columns.3.y }).min() { return y }
        var ys = planes.map { $0.transform.columns.3.y }
        ys += arView.raycast(from: c, allowing: .existingPlaneGeometry, alignment: .horizontal)
            .map { $0.worldTransform.columns.3.y }
        if ys.isEmpty {    // hiç düzlem yoksa tahmini yüzey (desenli zeminde ilk saniyeler)
            ys = arView.raycast(from: c, allowing: .estimatedPlane, alignment: .horizontal)
                .map { $0.worldTransform.columns.3.y }
        }
        ys = ys.filter { $0 < camY - 0.3 && $0 > camY - 2.0 }
        return ys.min()
    }

    /// Zemin desensiz mi (beyaz fayans, düz halı)? LiDAR'sız telefon zemini desenden tanır; kamerada çok az
    /// özellik noktası varsa kullanıcı uyarılır (14.12).
    var floorTooPlain: Bool {
        guard let frame = arView?.session.currentFrame else { return false }
        return (frame.rawFeaturePoints?.points.count ?? 0) < 40
    }

    /// Nişangahın o anki 3B noktası (metre): alt köşelerde zemin düzlemi, üst köşede 3. köşenin dikey doğrusu
    func centerWorldPoint() -> SIMD3<Float>? {
        guard let ray = centerRay() else { return nil }
        if points.count >= 3 {
            return Geometry.closestOnVertical(through: points[2], rayOrigin: ray.origin, rayDirection: ray.direction)
        }
        guard let y = floorY ?? detectFloorY() else { return nil }
        return Geometry.rayHitsHorizontal(origin: ray.origin, direction: ray.direction, planeY: y)
    }

    func startUpdates() {
        guard let arView else { return }
        let guide = AnchorEntity(world: .zero)
        let yellow = SimpleMaterial(color: .systemYellow, isMetallic: false)
        let blue = SimpleMaterial(color: .systemBlue, isMetallic: false)
        let l1 = ModelEntity(mesh: .generateBox(width: 0.003, height: 0.003, depth: 1), materials: [yellow])
        let l2 = ModelEntity(mesh: .generateBox(width: 0.003, height: 0.003, depth: 1), materials: [blue])
        l1.isEnabled = false
        l2.isEnabled = false
        guide.addChild(l1)
        guide.addChild(l2)
        arView.scene.addAnchor(guide.shadowless())
        guideAnchor = guide
        liveLine = l1
        verticalLine = l2
        updateSub = arView.scene.subscribe(to: SceneEvents.Update.self) { [weak self] _ in
            self?.onFrame()
        }
    }

    /// İki nokta arasına ince çubuk yerleştirir (uzunluk 1 m'lik kutunun z ölçeğiyle)
    static func place(_ e: ModelEntity, from a: SIMD3<Float>, to b: SIMD3<Float>) {
        let len = simd_distance(a, b)
        guard len > 0.002 else { e.isEnabled = false; return }
        let dir = (b - a) / len
        let up: SIMD3<Float> = abs(dir.y) > 0.9 ? [1, 0, 0] : [0, 1, 0]
        e.look(at: b, from: (a + b) / 2, upVector: up, relativeTo: nil)
        e.scale = [1, 1, len]
        e.isEnabled = true
    }

    private func line(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ color: UIColor) -> ModelEntity {
        let e = ModelEntity(mesh: .generateBox(width: 0.003, height: 0.003, depth: 1),
                            materials: [SimpleMaterial(color: color, isMetallic: false)])
        Self.place(e, from: a, to: b)
        return e
    }

    /// Her 2 karede bir: nişangah rengi, kılavuz çizgiler ve canlı ölçü
    private func onFrame() {
        frameCount += 1
        guard frameCount % 2 == 0 else { return }
        guard result == nil else {
            liveLine?.isEnabled = false
            verticalLine?.isEnabled = false
            return
        }
        let p = centerWorldPoint()
        let ready = (p != nil)
        if ready != surfaceReady {
            surfaceReady = ready
            if points.isEmpty { message = ready ? Self.prompts[0] : Self.searching }
        }
        if points.isEmpty, frameCount % 30 == 0 {
            if floorTooPlain {
                message = Self.plainFloor
            } else if message == Self.plainFloor {
                message = surfaceReady ? Self.prompts[0] : Self.searching
            }
        }
        guard let p else {
            recent.removeAll()
            liveLine?.isEnabled = false
            return
        }
        recent.append(p)
        if recent.count > 6 { recent.removeFirst(recent.count - 6) }

        if let last = points.last, let l = liveLine { Self.place(l, from: last, to: p) } else { liveLine?.isEnabled = false }
        if points.count >= 3, let v = verticalLine {
            Self.place(v, from: points[2], to: points[2] + SIMD3<Float>(0, 1.2, 0))
        } else {
            verticalLine?.isEnabled = false
        }

        guard frameCount % 6 == 0 else { return }
        switch points.count {
        case 1: live = String(format: "en ≈ %.1f cm", locale: .tr, Geometry.horizontalDistanceCM(points[0], p))
        case 2: live = String(format: "boy ≈ %.1f cm", locale: .tr, Geometry.horizontalDistanceCM(points[1], p))
        case 3: live = String(format: "yükseklik ≈ %.1f cm", locale: .tr, Geometry.heightAboveCM(p, base: points))
        default: live = ""
        }
    }

    func addPointAtCenter() {
        guard let arView, result == nil else { return }
        guard centerWorldPoint() != nil, !recent.isEmpty else {
            message = points.isEmpty ? Self.searching
                : "Nişangah kırmızı: telefonu biraz aşağı eğip köşeye tekrar nişan alın."
            return
        }
        // son karelerin ortalaması: el titremesi yumuşar
        var p = recent.reduce(SIMD3<Float>(repeating: 0), +) / Float(recent.count)
        if points.isEmpty { floorY = p.y }              // zemin sabitlenir
        if points.count < 3, let y = floorY { p.y = y }
        if points.count == 3 { p.x = points[2].x; p.z = points[2].z }   // üst köşe tam dikey doğruda
        points.append(p)
        recent.removeAll()
        if points.count < 4 { Haptics.point() }

        // Alt köşeler sarı, üst köşe mavi; köşeler arası kalıcı çizgi
        let color: UIColor = points.count <= 3 ? .systemYellow : .systemBlue
        let marker = ModelEntity(mesh: .generateSphere(radius: 0.006),
                                 materials: [SimpleMaterial(color: color, isMetallic: false)])
        let anchor = AnchorEntity(world: .zero)
        marker.position = p
        anchor.addChild(marker)
        if points.count >= 2 { anchor.addChild(line(points[points.count - 2], p, color)) }
        arView.scene.addAnchor(anchor.shadowless())
        anchors.append(anchor)

        if points.count == 4 {
            result = Geometry.boxDimensions(points[0], points[1], points[2], top: points[3])
            Haptics.success()
            message = "Ölçüm tamamlandı. Çerçeve eşyanın üstüne oturuyor mu? Oturmuyorsa Sıfırla."
            live = ""
            addWireframe()
        } else {
            message = Self.prompts[points.count]
        }
    }

    /// Ölçülen kutunun tel çerçevesi: ölçünün eşyaya oturup oturmadığı gözle kontrol edilsin
    private func addWireframe() {
        guard let arView, points.count == 4 else { return }
        let h = points[3].y - points[0].y
        let b0 = points[0], b1 = points[1], b2 = points[2], b3 = points[0] + (points[2] - points[1])
        let up = SIMD3<Float>(0, h, 0)
        let bottom = [b0, b1, b2, b3]
        let top = bottom.map { $0 + up }
        let anchor = AnchorEntity(world: .zero)
        let green = Brand.greenUI
        for i in 0..<4 {
            anchor.addChild(line(bottom[i], bottom[(i + 1) % 4], green))
            anchor.addChild(line(top[i], top[(i + 1) % 4], green))
            anchor.addChild(line(bottom[i], top[i], green))
        }
        arView.scene.addAnchor(anchor.shadowless())
        anchors.append(anchor)
    }

    /// Son noktayı geri al
    func undo() {
        guard !points.isEmpty else { return }
        if result != nil, let a = anchors.popLast() { arView?.scene.removeAnchor(a) }   // tel çerçeve
        result = nil
        points.removeLast()
        if let a = anchors.popLast() { arView?.scene.removeAnchor(a) }
        if points.isEmpty { floorY = nil }
        recent.removeAll()
        message = Self.prompts[points.count]
        live = ""
    }

    func reset() {
        anchors.forEach { arView?.scene.removeAnchor($0) }
        anchors.removeAll()
        points.removeAll()
        floorY = nil
        recent.removeAll()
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

extension Entity {
    /// Ölçüm çizgileri ve işaretler gölge düşürmesin (14.12): RealityKit'in gölge hesabı (meshShadowCalculateMip)
    /// iPhone 13'te Xcode'a bağlı çalışırken Metal doğrulamasına takılıp uygulamayı donduruyordu.
    @discardableResult
    func shadowless() -> Self {
        components.set(GroundingShadowComponent(castsShadow: false))
        components.set(DynamicLightShadowComponent(castsShadow: false))
        for child in children { child.shadowless() }
        return self
    }
}

struct ARViewContainer: UIViewRepresentable {
    let controller: any ARPointPicking

    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        // Ölçümde gölge, hareket bulanıklığı vb. gereksiz. Gölge hesabı (meshShadowCalculateMip) Xcode'a bağlı
        // çalışırken Metal doğrulamasına takılıp uygulamayı durduruyordu (9.12, iPhone 13). Kapatılır.
        arView.renderOptions.formUnion([.disableGroundingShadows, .disableMotionBlur, .disableDepthOfField,
                                        .disableCameraGrain])
        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal, .vertical]
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            config.sceneReconstruction = .mesh          // LiDAR'lı telefonlarda yüzeyler anında bulunur
        }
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
                    .foregroundStyle(controller.surfaceReady ? Brand.success : .red)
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
                .tint(Brand.greenDeep)                       // ana eylem düğmeleri hep su yeşili
                .foregroundStyle(Brand.onAction)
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
