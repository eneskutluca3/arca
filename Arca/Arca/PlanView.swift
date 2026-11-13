//
//  PlanView.swift
//  Arca
//
//  Yerleştirme planının 3B, adım adım gösterimi (H6). SceneKit kullanır.
//  Her adımda bir eşya eklenir; o adımın eşyası vurgulanır.
//
//  Eksen eşlemesi (cm → SceneKit metre):
//    plan x (genişlik)  → SceneKit x
//    plan z (yükseklik) → SceneKit y (yukarı)
//    plan y (derinlik)  → SceneKit z (bagaj ağzı kameraya bakar)
//

import SwiftUI
import SceneKit

struct PlanView: View {
    let plan: PackPlan
    @State private var step: Int = 1
    @State private var scene: SCNScene
    @State private var camera: SCNNode

    init(plan: PackPlan) {
        self.plan = plan
        let (s, cam) = Self.makeScene(plan)
        _scene = State(initialValue: s)
        _camera = State(initialValue: cam)
    }

    private var total: Int { plan.boxes.count }

    var body: some View {
        VStack(spacing: 0) {
            SceneView(scene: scene,
                      pointOfView: camera,
                      options: [.allowsCameraControl, .autoenablesDefaultLighting])
                .background(Color(.systemGroupedBackground))
                .onAppear { updateVisibility() }
                .onChange(of: step) { updateVisibility() }

            stepPanel
        }
        .navigationTitle(plan.trunk.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Alt panel: adım kontrolü ve bilgi

    private var stepPanel: some View {
        VStack(spacing: 12) {
            if total > 0 {
                let b = plan.boxes[step - 1]
                Text("Adım \(step)/\(total): \(b.name)")
                    .font(.headline)
                Text(String(format: "Konum: soldan %.0f cm, arkadan %.0f cm, tabandan %.0f cm",
                            b.x, b.y, b.z))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)

                HStack(spacing: 24) {
                    Button { step = max(1, step - 1) } label: {
                        Image(systemName: "chevron.left.circle.fill").font(.system(size: 40))
                    }
                    .disabled(step == 1)
                    Button { step = min(total, step + 1) } label: {
                        Image(systemName: "chevron.right.circle.fill").font(.system(size: 40))
                    }
                    .disabled(step == total)
                }
            } else {
                Text("Hiçbir eşya yerleştirilemedi.").font(.headline)
            }

            HStack {
                Text(String(format: "Hacim kullanımı: %%%.0f", plan.volumeUtilization * 100))
                Spacer()
                Text("\(total) yerleşti · \(plan.unplaced.count) sığmadı")
            }
            .font(.subheadline)

            if !plan.unplaced.isEmpty {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(plan.unplaced, id: \.self) { name in
                            suggestionCard(name: name,
                                           suggestion: plan.suggestions.first { $0.itemName == name })
                        }
                    }
                }
                .frame(maxHeight: 180)
            }
        }
        .padding()
        .background(.bar)
    }

    // MARK: - Öneri kartı (H6)

    private func suggestionCard(name: String, suggestion: PlanSuggestion?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("\(name) bagaja sığmadı", systemImage: "exclamationmark.triangle.fill")
                .font(.subheadline.bold())
                .foregroundStyle(.orange)
            if let place = suggestion?.cabinPlace {
                Label("Kabinde: \(place)", systemImage: "car.side")
                    .font(.caption)
            }
            if let removals = suggestion?.removals, !removals.isEmpty {
                Text("Bagaja almak için şunlardan birini çıkarın:")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(removals, id: \.self) { r in
                    let cabin = r.removedCabinPlace.compactMap { $0 }
                    Text("• " + r.removeNames.joined(separator: " + ")
                         + String(format: " (%.0f L)", r.removedVolumeL)
                         + (cabin.isEmpty ? "" : " → " + cabin.joined(separator: ", ")))
                        .font(.caption)
                }
            } else if suggestion?.cabinPlace == nil {
                Text("Öneri bulunamadı.").font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - 3B sahne

    private static let palette: [UIColor] = [.systemBlue, .systemOrange, .systemGreen, .systemPurple,
                                             .systemTeal, .systemPink, .systemYellow, .systemIndigo,
                                             .systemBrown, .systemMint]

    /// cm cinsinden plan kutusunu SceneKit konumuna çevirir (kutunun merkezi, metre).
    private static func position(x: Double, y: Double, z: Double, dx: Double, dy: Double, dz: Double) -> SCNVector3 {
        SCNVector3(Float((x + dx / 2) / 100), Float((z + dz / 2) / 100), Float((y + dy / 2) / 100))
    }

    private static func boxNode(dx: Double, dy: Double, dz: Double, color: UIColor,
                         transparency: CGFloat = 1) -> SCNNode {
        let g = SCNBox(width: dx / 100, height: dz / 100, length: dy / 100, chamferRadius: 0.003)
        let m = SCNMaterial()
        m.diffuse.contents = color
        m.transparency = transparency
        g.materials = [m]
        return SCNNode(geometry: g)
    }

    private static func makeScene(_ plan: PackPlan) -> (SCNScene, SCNNode) {
        let scene = SCNScene()
        let root = scene.rootNode
        let t = plan.trunk

        // Bagaj: tabanı ve yarı saydam hacmi
        let floor = boxNode(dx: t.W, dy: t.D, dz: 0.5, color: .systemGray3)
        floor.position = position(x: 0, y: 0, z: -0.5, dx: t.W, dy: t.D, dz: 0.5)
        root.addChildNode(floor)

        let shell = boxNode(dx: t.W, dy: t.D, dz: t.H, color: .systemGray, transparency: 0.08)
        shell.position = position(x: 0, y: 0, z: 0, dx: t.W, dy: t.D, dz: t.H)
        root.addChildNode(shell)

        // Arka duvar (arka koltuk tarafı) — yönü anlamak için
        let back = boxNode(dx: t.W, dy: 1, dz: t.H, color: .systemGray2, transparency: 0.5)
        back.position = position(x: 0, y: -1, z: 0, dx: t.W, dy: 1, dz: t.H)
        root.addChildNode(back)

        // Engeller (tekerlek davlumbazı vb.)
        for o in t.obstacles {
            let n = boxNode(dx: o.dx, dy: o.dy, dz: o.dz, color: .darkGray)
            n.position = position(x: o.x, y: o.y, z: o.z, dx: o.dx, dy: o.dy, dz: o.dz)
            root.addChildNode(n)
        }

        // Eşyalar
        for b in plan.boxes {
            let color = palette[(b.step - 1) % palette.count]
            let n = boxNode(dx: b.dx - 0.4, dy: b.dy - 0.4, dz: b.dz - 0.4, color: color)
            n.name = "item-\(b.step)"
            n.position = position(x: b.x, y: b.y, z: b.z, dx: b.dx, dy: b.dy, dz: b.dz)
            root.addChildNode(n)
        }

        // Kamera: bagaj ağzının önünden, hafif yukarıdan
        let cam = SCNNode()
        cam.camera = SCNCamera()
        cam.camera?.fieldOfView = 50
        cam.position = SCNVector3(Float(t.W / 200), Float(t.H / 100 * 1.8), Float(t.D / 100 * 2.6))
        cam.look(at: SCNVector3(Float(t.W / 200), Float(t.H / 300), Float(t.D / 200)))
        root.addChildNode(cam)

        return (scene, cam)
    }

    /// Şu adıma kadar olan eşyaları gösterir; şu anki eşyayı vurgular.
    private func updateVisibility() {
        for b in plan.boxes {
            guard let n = scene.rootNode.childNode(withName: "item-\(b.step)", recursively: false) else { continue }
            n.isHidden = b.step > step
            n.opacity = b.step == step ? 1.0 : 0.55
        }
    }
}

#Preview {
    NavigationStack { PlanView(plan: .demo) }
}
