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

    init(plan: PackPlan) {
        self.plan = plan
        let (s, cam) = TrunkSceneBuilder.makeScene(plan)
        _scene = State(initialValue: s)
        _camera = State(initialValue: cam)
    }

    private var total: Int { plan.boxes.count }

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topTrailing) {
                SceneView(scene: scene,
                          pointOfView: camera,
                          options: [.allowsCameraControl])
                    .background(LinearGradient(colors: [Color(white: 0.16), Color(white: 0.08)],
                                               startPoint: .top, endPoint: .bottom))
                    .onAppear { TrunkSceneBuilder.show(scene: scene, plan: plan, upTo: step, animation: nil) }
                    .onChange(of: step) { old, new in
                        // tek adım ileri → eşya yüklenir; tek adım geri → son eşya çıkarılır; atlama → anında
                        let anim: TrunkSceneBuilder.StepAnimation? =
                            new == old + 1 ? .enter(new) : (new == old - 1 ? .exit(old) : nil)
                        TrunkSceneBuilder.show(scene: scene, plan: plan, upTo: new, animation: anim, speed: speed)
                        if case .enter(_)? = anim {
                            let landing = TrunkSceneBuilder.landTime(speed: speed)
                            Task {
                                try? await Task.sleep(for: .seconds(landing))
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()   // eşya yerine oturdu
                            }
                        }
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
                let wait = step == 0 ? 0.3 : TrunkSceneBuilder.enterDuration(speed: speed) + 0.3 / speed
                try? await Task.sleep(for: .seconds(wait))
                if !playing { break }
                step += 1
            }
            playing = false
        }
    }

    // MARK: - Lejant

    private var legend: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("Arka koltuk", systemImage: "arrow.up").font(.caption2)
            Label("Bagaj ağzı", systemImage: "arrow.down").font(.caption2)
        }
        .padding(8)
        .foregroundStyle(.white.opacity(0.85))
        .background(.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 8))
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
                Slider(value: Binding(get: { Double(step) },
                                      set: { v in playing = false; step = Int(v.rounded()) }),
                       in: 0...Double(total), step: 1)
                    .tint(.accentColor)
                    .accessibilityLabel("Yükleme adımı")

                HStack(spacing: 28) {
                    Button {
                        speed = speed >= 2 ? 0.5 : speed * 2
                    } label: {
                        Text(speed == 0.5 ? "0,5×" : (speed == 1 ? "1×" : "2×"))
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
        return "\(depth), \(side), \(level)"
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
