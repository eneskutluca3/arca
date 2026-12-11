//
//  LoadingModeView.swift
//  Arca
//
//  Yükleme modu: bagajın başında, telefon elde ya da bir yere dayalıyken planı adım adım uygulamak için.
//  Tam ekran, büyük yazı, tek büyük "Yerleştirdim" düğmesi, isteğe bağlı sesli anlatım (Türkçe),
//  kaydırarak ileri / geri, ekran kararmaz. Üstte o anki adımın 3B görünümü (eşya yerine iner, adı görünür).
//

import SwiftUI
import SceneKit
import AVFoundation
import UIKit

struct LoadingModeView: View {
    let plan: PackPlan
    @Environment(\.dismiss) private var dismiss
    @State private var current = 1                 // şimdi yerleştirilecek eşya (1…total); total + 1 = bitti
    @State private var scene: SCNScene
    @State private var camera: SCNNode
    @State private var speaker = Speaker()
    @AppStorage("loadingModeVoice") private var voiceOn = true

    init(plan: PackPlan) {
        self.plan = plan
        let (s, cam) = TrunkSceneBuilder.makeScene(plan)
        _scene = State(initialValue: s)
        _camera = State(initialValue: cam)
    }

    private var total: Int { plan.boxes.count }
    private var done: Bool { current > total }
    private var box: PlannedBox? { done ? nil : plan.boxes[current - 1] }

    var body: some View {
        VStack(spacing: 14) {
            header
            TrunkSceneView(scene: scene, pointOfView: camera,
                           target: SCNVector3(Float(plan.trunk.W / 200), Float(plan.trunk.H / 300), Float(plan.trunk.D / 200)))
                .background(LinearGradient(colors: [Color(red: 0.95, green: 0.96, blue: 0.98),
                                                    Color(red: 0.84, green: 0.87, blue: 0.91)],
                                           startPoint: .top, endPoint: .bottom))
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .frame(maxHeight: .infinity)

            Group {
                if let b = box { itemCard(b) } else { finishCard }
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 30).onEnded { g in
                guard abs(g.translation.width) > abs(g.translation.height) else { return }
                if g.translation.width < 0 { next() } else { back() }
            })

            buttons
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            TrunkSceneBuilder.show(scene: scene, plan: plan, upTo: 0, animation: nil)
            showCurrent(from: 0)
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            speaker.stop()
        }
        .onChange(of: current) { old, new in showCurrent(from: old) }
        .onChange(of: voiceOn) { _, on in if on { speakCurrent() } else { speaker.stop() } }
    }

    // MARK: - Üst çubuk

    private var header: some View {
        VStack(spacing: 10) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.headline)
                        .frame(width: 40, height: 40)
                        .background(.thinMaterial, in: Circle())
                }
                .accessibilityLabel("Yükleme modunu kapat")
                Spacer()
                Text(done ? "Bitti" : "\(current) / \(total)")
                    .font(.headline.monospacedDigit())
                Spacer()
                Button { voiceOn.toggle() } label: {
                    Image(systemName: voiceOn ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .font(.headline)
                        .frame(width: 40, height: 40)
                        .background(.thinMaterial, in: Circle())
                }
                .accessibilityLabel(voiceOn ? "Sesli anlatımı kapat" : "Sesli anlatımı aç")
            }
            .foregroundStyle(.primary)
            ProgressView(value: Double(min(current - 1, total)), total: Double(max(total, 1)))
                .tint(done ? .green : .accentColor)
                .animation(.easeInOut(duration: 0.3), value: current)
        }
        .padding(.top, 8)
    }

    // MARK: - Eşya kartı

    private func itemCard(_ b: PlannedBox) -> some View {
        VStack(spacing: 10) {
            Text(b.name)
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
            if !b.marks.isEmpty { MarkChips(marks: b.marks) }
            Text(plan.placementText(b))
                .font(.title3.weight(.medium))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let tip = Self.handlingTip(b) {
                Label(tip, systemImage: "hand.raised.fill")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Text(String(format: "Kapladığı yer: %.0f en × %.0f derinlik × %.0f yükseklik (cm)", b.dx, b.dy, b.dz))
                .font(.footnote.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .id(current)
        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                removal: .opacity))
    }

    private var finishCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 48))
                .foregroundStyle(.green)
            Text("Yükleme tamamlandı")
                .font(.system(size: 28, weight: .bold, design: .rounded))
            Text(String(format: "%d eşya yerleşti · bagaj %%%.0f dolu", total, plan.volumeUtilization * 100))
                .font(.headline)
                .foregroundStyle(.secondary)
            if !plan.unplaced.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Bagaja sığmayanlar").font(.subheadline.bold())
                    ForEach(plan.unplaced, id: \.self) { name in
                        let place = plan.suggestions.first { $0.itemName == name }?.cabinPlace
                        Label(name + (place.map { " → kabinde: \($0)" } ?? ""), systemImage: "car.side")
                            .font(.subheadline)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .transition(.scale(scale: 0.9).combined(with: .opacity))
    }

    // MARK: - Düğmeler

    private var buttons: some View {
        HStack(spacing: 12) {
            Button { back() } label: {
                Image(systemName: done ? "arrow.counterclockwise" : "chevron.left")
                    .font(.title2.weight(.semibold))
                    .frame(width: 64, height: 64)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .disabled(current == 1)
            .accessibilityLabel(done ? "Baştan başla" : "Önceki eşya")

            Button { done ? dismiss() : next() } label: {
                Label(done ? "Kapat" : (current == total ? "Yerleştirdim · Bitir" : "Yerleştirdim"),
                      systemImage: done ? "xmark" : "checkmark")
                    .font(.title3.weight(.bold))
                    .frame(maxWidth: .infinity, minHeight: 64)
                    .foregroundStyle(.white)
                    .background(done ? Color.gray : Color.accentColor,
                                in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Akış

    private func next() {
        guard !done else { return }
        withAnimation(.spring(duration: 0.35)) { current += 1 }
        if done {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } else {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
    }

    private func back() {
        if done && current - 1 == total && current > 1 {
            // Bitti ekranında sol düğme: baştan başla
            withAnimation(.spring(duration: 0.35)) { current = 1 }
            return
        }
        guard current > 1 else { return }
        withAnimation(.spring(duration: 0.35)) { current -= 1 }
    }

    /// 3B'yi ve sesi o anki adıma getirir. Sırayla ilerlerken eşya yükleme animasyonuyla girer.
    private func showCurrent(from old: Int) {
        TrunkSceneBuilder.showPickLabel(scene: scene, plan: plan, step: nil)
        let target = min(current, total)
        let shownOld = min(old, total)
        var anim: TrunkSceneBuilder.StepAnimation? = nil
        if target == shownOld + 1 { anim = .enter(target) } else if target == shownOld - 1 { anim = .exit(shownOld) }
        if target != shownOld || old == 0 {
            TrunkSceneBuilder.show(scene: scene, plan: plan, upTo: target, animation: anim)
        }
        if !done {
            let step = current
            let wait = anim == .enter(target) ? TrunkSceneBuilder.landTime(speed: 1) : 0.05
            Task {
                try? await Task.sleep(for: .seconds(wait))
                if current == step { TrunkSceneBuilder.showPickLabel(scene: scene, plan: plan, step: step) }
            }
        }
        speakCurrent()
    }

    private func speakCurrent() {
        guard voiceOn else { return }
        if let b = box {
            var text = "\(current). \(b.name). \(plan.placementText(b))."
            if let tip = Self.handlingTip(b) { text += " \(tip)" }
            speaker.say(text)
        } else {
            speaker.say(plan.unplaced.isEmpty ? "Yükleme tamamlandı." : "Yükleme tamamlandı. \(plan.unplaced.count) eşya bagaja sığmadı.")
        }
    }

    /// Eşyayı nasıl tutup bırakacağına dair kısa uyarı (işaretlerden).
    static func handlingTip(_ b: PlannedBox) -> String? {
        var tips: [String] = []
        if b.fragile == true {
            switch TopLoad(rawValue: b.topLoad ?? "") ?? .nothing {
            case .nothing: tips.append("Kırılabilir, yavaşça bırakın; üstüne hiçbir şey gelmeyecek.")
            case .light: tips.append("Kırılabilir, yavaşça bırakın; üstüne yalnız hafif eşya gelecek.")
            case .anything: tips.append("Kırılabilir, yavaşça bırakın.")
            }
        }
        if b.upright == true { tips.append("Dik tutun, yan yatırmayın.") }
        if b.heavy == true { tips.append("Ağır, iki elle ve dizlerden güç alarak kaldırın.") }
        if b.access == true { tips.append("Kapağa yakın kalacak; önüne ve üstüne bir şey gelmeyecek.") }
        return tips.isEmpty ? nil : tips.joined(separator: " ")
    }
}

/// İşaret etiketleri (kırılır, dik, yumuşak…): renkli kapsüller.
struct MarkChips: View {
    let marks: [ItemMark]
    var body: some View {
        HStack(spacing: 4) {
            ForEach(marks, id: \.self) { m in
                Label(m.label, systemImage: m.symbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(red: m.rgb.0, green: m.rgb.1, blue: m.rgb.2), in: Capsule())
                    .lineLimit(1)
            }
        }
    }
}

extension PackPlan {
    /// İnsan diliyle konum: "En arkaya (koltuğa yaslı), sol tarafa, tabana"
    func placementText(_ b: PlannedBox) -> String {
        let t = trunk
        let depth: String = b.y < 1 ? "en arkaya (koltuğa yaslı)"
            : (b.y + b.dy > t.D - 1 ? "bagaj ağzının önüne" : String(format: "arkadan %.0f cm ileriye", b.y))
        let cx = b.x + b.dx / 2
        let side: String = cx < t.W * 0.35 ? "sol tarafa" : (cx > t.W * 0.65 ? "sağ tarafa" : "ortaya")
        let level: String = b.z < 1 ? "tabana" : String(format: "%.0f cm yükseğe, alttakinin üstüne", b.z)
        let squeeze: String = (b.reshaped == true)
            ? String(format: " · şekil vererek %.0f × %.0f × %.0f cm'lik boşluğa yerleştirin", b.dx, b.dy, b.dz)
            : ((b.squeezed == true) ? " · biraz bastırarak (sıkıştırarak) yerleştirin" : "")
        let s = "\(depth), \(side), \(level)" + squeeze
        return s.prefix(1).uppercased() + s.dropFirst()
    }
}

/// Türkçe sesli anlatım. Telefon sessizdeyken de konuşur, çalan müziği kısar.
final class Speaker {
    private let synth = AVSpeechSynthesizer()

    func say(_ text: String) {
        synth.stopSpeaking(at: .immediate)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)
        let u = AVSpeechUtterance(string: text.replacingOccurrences(of: " cm", with: " santim"))
        u.voice = AVSpeechSynthesisVoice(language: "tr-TR")
        u.rate = AVSpeechUtteranceDefaultSpeechRate * 0.95
        synth.speak(u)
    }

    func stop() {
        synth.stopSpeaking(at: .immediate)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

#Preview {
    LoadingModeView(plan: .demo)
}
