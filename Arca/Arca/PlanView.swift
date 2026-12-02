//
//  PlanView.swift
//  Arca
//
//  Yerleştirme planının 3B, adım adım ve animasyonlu gösterimi (H6). SceneKit kullanır.
//
//  Eksen eşlemesi (plan cm → SceneKit metre):
//    plan x (genişlik)  → SceneKit x
//    plan z (yükseklik) → SceneKit y (yukarı)
//    plan y (derinlik)  → SceneKit z   (0 = arka koltuk, D = bagaj ağzı; ağız kameraya bakar)
//

import SwiftUI
import SceneKit
import UIKit

struct PlanView: View {
    let plan: PackPlan
    @State private var step: Int = 0          // 0 = boş bagaj
    @State private var playing = false
    @State private var speed: Double = 1.0     // 0,5× / 1× / 2×
    @State private var scene: SCNScene
    @State private var camera: SCNNode
    @State private var homeTransform: SCNMatrix4 = SCNMatrix4Identity   // başlangıç kamera konumu
    @State private var viewID: Int = 0                                    // görünümü sıfırlamak için
    @State private var picked: Int? = nil                                 // dokunulan eşya (üstünde ad balonu)

    init(plan: PackPlan) {
        self.plan = plan
        let (s, cam) = TrunkSceneBuilder.makeScene(plan)
        _scene = State(initialValue: s)
        _camera = State(initialValue: cam)
        _homeTransform = State(initialValue: cam.transform)
    }

    private var total: Int { plan.boxes.count }

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topTrailing) {
                TrunkSceneView(scene: scene, pointOfView: camera,
                               target: SCNVector3(Float(plan.trunk.W / 200), Float(plan.trunk.H / 300), Float(plan.trunk.D / 200)),
                               onPick: { s in picked = (s == picked) ? nil : s })
                    .id(viewID)
                    .background(LinearGradient(colors: [Color(red: 0.95, green: 0.96, blue: 0.98),
                                                        Color(red: 0.84, green: 0.87, blue: 0.91)],
                                               startPoint: .top, endPoint: .bottom))
                    .onAppear { TrunkSceneBuilder.show(scene: scene, plan: plan, upTo: step, animation: nil) }
                    .onChange(of: step) { old, new in
                        stepChanged(from: old, to: new)
                        if let p = picked, p > new { picked = nil }     // geri alınan eşyanın balonu kalmasın
                    }
                    .onChange(of: picked) { _, new in
                        TrunkSceneBuilder.showPickLabel(scene: scene, plan: plan, step: new)
                    }

                legend
                    .padding(10)
            }
            stepPanel
        }
        .navigationTitle(plan.trunk.name)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: playing) {
            guard playing else { return }
            if step >= total { step = 0 }
            while playing && step < total {
                // bir sonraki eşya, öncekinin animasyonu bitince (+ kısa bir duraklama) yüklenir
                let wait: Double = stepPause
                try? await Task.sleep(for: .seconds(wait))
                if !playing { break }
                step += 1
            }
            playing = false
        }
    }

    /// Tek adım ileri → eşya yüklenir; tek adım geri → son eşya çıkarılır; atlama → anında gösterilir.
    private func stepChanged(from old: Int, to new: Int) {
        var anim: TrunkSceneBuilder.StepAnimation? = nil
        if new == old + 1 {
            anim = .enter(new)
        } else if new == old - 1 {
            anim = .exit(old)
        }
        TrunkSceneBuilder.show(scene: scene, plan: plan, upTo: new, animation: anim, speed: speed)
        if new == old + 1 {
            let landing: Double = TrunkSceneBuilder.landTime(speed: speed)
            Task {
                try? await Task.sleep(for: .seconds(landing))
                UIImpactFeedbackGenerator(style: .light).impactOccurred()   // eşya yerine oturdu
            }
        }
    }

    /// Oynatmada iki eşya arasındaki bekleme (s)
    private var stepPause: Double {
        if step == 0 { return 0.3 }
        return TrunkSceneBuilder.enterDuration(speed: speed) + 0.3 / speed
    }

    private var speedLabel: String {
        if speed < 0.75 { return "0,5×" }
        if speed < 1.5 { return "1×" }
        return "2×"
    }

    private var stepValue: Binding<Double> {
        Binding<Double>(
            get: { Double(step) },
            set: { (v: Double) in
                playing = false
                step = Int(v.rounded())
            })
    }

    // MARK: - Lejant

    private var legend: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("Arka koltuk", systemImage: "arrow.up").font(.caption2)
            Label("Bagaj ağzı", systemImage: "arrow.down").font(.caption2)
            Button {
                camera.transform = homeTransform
                viewID += 1
            } label: {
                Label("Görünümü sıfırla", systemImage: "scope").font(.caption2)
            }
            .buttonStyle(.plain)
        }
        .padding(8)
        .foregroundStyle(.primary.opacity(0.8))
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    // MARK: - Oynatma düğmeleri

    private var controls: some View {
        HStack(spacing: 28) {
            Button {
                if speed >= 2 { speed = 0.5 } else { speed = speed * 2 }
            } label: {
                Text(verbatim: speedLabel)
                    .font(.subheadline.monospacedDigit().bold())
                    .frame(width: 44)
            }
            .accessibilityLabel("Animasyon hızı")
    
            Button { playing = false; step = max(0, step - 1) } label: {
                Image(systemName: "backward.fill").font(.title2)
            }
            .disabled(step == 0)
    
            Button { playing.toggle() } label: {
                Image(systemName: playing ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 48))
            }
    
            Button { playing = false; step = min(total, step + 1) } label: {
                Image(systemName: "forward.fill").font(.title2)
            }
            .disabled(step == total)
    
            Button { playing = false; step = 0 } label: {
                Image(systemName: "arrow.counterclockwise").font(.title3)
            }
            .frame(width: 44)
            .disabled(step == 0)
            .accessibilityLabel("Baştan başla")
        }
    }

    // MARK: - Alt panel

    private var stepPanel: some View {
        VStack(spacing: 12) {
            // Adım bilgisi
            Group {
                if step == 0 {
                    Text(total > 0 ? "Boş bagaj · ▶ ile yüklemeyi izleyin" : "Hiçbir eşya yerleştirilemedi.")
                        .font(.headline)
                } else {
                    let b = plan.boxes[step - 1]
                    VStack(spacing: 4) {
                        Text("\(step). \(b.name)").font(.headline)
                        if !b.marks.isEmpty {
                            HStack(spacing: 4) {
                                ForEach(b.marks, id: \.self) { m in
                                    Label(m.label, systemImage: m.symbol)
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(Color(red: m.rgb.0, green: m.rgb.1, blue: m.rgb.2), in: Capsule())
                                        .lineLimit(1)
                                }
                            }
                        }
                        Text(positionDescription(b))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
            }
            .frame(minHeight: 44)

            // Adım kaydırıcısı: sürükleyerek istenen adıma gidilir
            if total > 0 {
                Slider(value: stepValue, in: 0...Double(total), step: 1)
                    .tint(.accentColor)
                    .accessibilityLabel("Yükleme adımı")

                controls
            }

            HStack {
                Label(String(format: "%%%.0f dolu", plan.volumeUtilization * 100), systemImage: "cube.fill")
                Spacer()
                Label("\(total) yerleşti", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                if !plan.unplaced.isEmpty {
                    Label("\(plan.unplaced.count) sığmadı", systemImage: "xmark.circle.fill")
                        .foregroundStyle(.orange)
                }
            }
            .font(.subheadline)

            if let c = plan.computeMs {
                Text(String(format: "Hesaplama %.2f s", c / 1000)
                     + (plan.roundTripMs.map { String(format: " · toplam (ağ dahil) %.2f s", $0 / 1000) } ?? ""))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            if !plan.unplaced.isEmpty {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(plan.unplaced, id: \.self) { name in
                            suggestionCard(name: name,
                                           suggestion: plan.suggestions.first { $0.itemName == name })
                        }
                    }
                }
                .frame(maxHeight: 170)
            }
        }
        .padding()
        .background(.bar)
    }

    /// İnsan diliyle konum: "En arkaya, sol tarafa, tabana"
    private func positionDescription(_ b: PlannedBox) -> String {
        let t = plan.trunk
        let depth: String = b.y < 1 ? "en arkaya (koltuğa yaslı)"
            : (b.y + b.dy > t.D - 1 ? "bagaj ağzının önüne" : String(format: "arkadan %.0f cm ileriye", b.y))
        let cx = b.x + b.dx / 2
        let side: String = cx < t.W * 0.35 ? "sol tarafa" : (cx > t.W * 0.65 ? "sağ tarafa" : "ortaya")
        let level: String = b.z < 1 ? "tabana" : String(format: "%.0f cm yükseğe, alttakinin üstüne", b.z)
        let squeeze: String = (b.squeezed == true) ? " · biraz bastırarak (sıkıştırarak) yerleştirin" : ""
        return "\(depth), \(side), \(level)" + squeeze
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
}

#Preview {
    NavigationStack { PlanView(plan: .demo) }
}

/// SceneKit görünümü: 4× kenar yumuşatma (tırtıklı kenar yok), bagajın ortası etrafında döner, zeminin altına inmez.
struct TrunkSceneView: UIViewRepresentable {
    let scene: SCNScene
    let pointOfView: SCNNode
    let target: SCNVector3
    var onPick: (Int?) -> Void = { _ in }

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    /// Dokunulan noktadaki eşyayı bulur (görünür "item-N" düğümü); boş yere dokunulursa nil.
    @MainActor final class Coordinator: NSObject {
        var onPick: (Int?) -> Void
        init(onPick: @escaping (Int?) -> Void) { self.onPick = onPick }

        @objc func tapped(_ g: UITapGestureRecognizer) {
            guard let v = g.view as? SCNView else { return }
            let hits = v.hitTest(g.location(in: v), options: [.searchMode: SCNHitTestSearchMode.all.rawValue])
            for h in hits {
                var n: SCNNode? = h.node
                while let c = n {
                    if let name = c.name, name.hasPrefix("item-"), let s = Int(name.dropFirst(5)) {
                        onPick(s)
                        return
                    }
                    n = c.parent
                }
            }
            onPick(nil)
        }
    }

    func makeUIView(context: Context) -> SCNView {
        let v = SCNView(frame: .zero)
        v.scene = scene
        v.pointOfView = pointOfView
        v.backgroundColor = .clear
        v.antialiasingMode = .multisampling4X
        v.preferredFramesPerSecond = 60
        v.allowsCameraControl = true
        let c = v.defaultCameraController
        c.interactionMode = .orbitTurntable
        c.inertiaEnabled = true
        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tapped(_:)))
        v.addGestureRecognizer(tap)
        return v
    }

    func updateUIView(_ uiView: SCNView, context: Context) { context.coordinator.onPick = onPick }
}
