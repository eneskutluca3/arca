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
    @State private var plan: PackPlan
    @State private var showUnplaced = false        // sığmayan eşyaların tam listesi
    private let items: [PackItem]                                         // yeniden planlama için (9.12)
    private let onMustFit: ((String) -> Void)?                            // "bu bagajda olmalı" listeye de yazılsın
    @State private var options: [PackPlan]                                // önerilen + alternatifler
    @State private var selected: Int = 0
    @State private var guidance: [String: ItemGuidance] = [:]             // kullanıcının yönlendirmeleri
    @State private var history: [(PackPlan, [PackPlan], [String: ItemGuidance])] = []   // geri al
    @State private var replanning = false
    @State private var changeNote: String?
    @State private var replanError: String?
    @AppStorage("serverAddress") private var serverAddress = ""
    @State private var step: Int = 0          // 0 = boş bagaj
    @State private var playing = false
    @State private var speed: Double = 1.0     // 0,5× / 1× / 2×
    @State private var scene: SCNScene
    @State private var camera: SCNNode
    @State private var homeTransform: SCNMatrix4 = SCNMatrix4Identity   // başlangıç kamera konumu
    @State private var viewID: Int = 0                                    // görünümü sıfırlamak için
    @State private var picked: Int? = nil                                 // dokunulan eşya (üstünde ad balonu)
    @State private var loading = false                                    // yükleme modu (tam ekran)

    init(plan: PackPlan, items: [PackItem] = [], onMustFit: ((String) -> Void)? = nil) {
        self.items = items
        self.onMustFit = onMustFit
        var main = plan
        main.alternatives = []
        _plan = State(initialValue: main)
        _options = State(initialValue: [main] + plan.alternatives)
        let (s, cam) = TrunkSceneBuilder.makeScene(main)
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
                    .background(Brand.sceneBackground)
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

                VStack {
                    Spacer()
                    if let note = changeNote { changeBanner(note) }
                    if let s = picked, let b = plan.boxes.first(where: { $0.step == s }) { pickBar(b) }
                }
                .padding(10)
                .frame(maxWidth: .infinity)

                if replanning {
                    ProgressView("Yeniden planlanıyor…")
                        .padding(14)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            stepPanel
        }
        .navigationTitle(plan.trunk.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showUnplaced) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(plan.unplaced.indices, id: \.self) { i in unplacedCard(i) }
                    }
                    .padding()
                }
                .background(BrandBackground().ignoresSafeArea())
                .navigationTitle("Sığmayan eşyalar")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button("Bitti") { showUnplaced = false } }
                }
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { playing = false; loading = true } label: {
                    Label("Yükle", systemImage: "shippingbox.and.arrow.backward")
                        .labelStyle(.titleAndIcon)
                }
                .disabled(total == 0)
                .accessibilityLabel("Yükleme modu")
            }
        }
        .fullScreenCover(isPresented: $loading) { LoadingModeView(plan: plan) }
        .onChange(of: selected) { _, i in
            guard options.indices.contains(i), options[i] != plan else { return }
            changeNote = nil
            load(options[i])
        }
        .alert("Yeniden planlanamadı", isPresented: Binding(get: { replanError != nil }, set: { if !$0 { replanError = nil } })) {
            Button("Tamam", role: .cancel) {}
        } message: { Text(replanError ?? "") }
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
        // 16.12 sadeleştirme: sonuç (doluluk, yerleşen/sığmayan, süre) en üstte tek satırda; ardından adım
        // bilgisi, kaydırıcı ve oynatma; alternatifler ve sığmayanlar en altta. 3B sahneye dokunulmadı.
        VStack(spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                fillRing
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 1) {
                    Text(plan.unplaced.isEmpty ? "\(total) eşya yerleşti" : "\(total)/\(total + plan.unplaced.count) yerleşti")
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                    if !plan.unplaced.isEmpty {
                        Text("\(plan.unplaced.count) eşya sığmadı")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Brand.warning)
                    }
                    if let c = plan.computeMs {
                        // Kullanıcıya yalnız hesaplama süresi (H2 ölçütü); ağ dahil toplam süre deney betiklerinde ölçülür
                        Text(String(format: "%.1f sn'de hesaplandı", c / 1000).replacingOccurrences(of: ".", with: ","))
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }

            Divider()

            // Adım bilgisi
            Group {
                if step == 0 {
                    Text(total > 0 ? "Boş bagaj · ▶ ile yüklemeyi izleyin" : "Hiçbir eşya yerleştirilemedi.")
                        .font(.headline)
                } else {
                    let b = plan.boxes[step - 1]
                    VStack(spacing: 3) {
                        Text("\(step). \(b.name)").font(.headline)
                        if !b.marks.isEmpty { marksText(b.marks).font(.caption.weight(.medium)) }
                        Text(plan.placementText(b))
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
                    .tint(Brand.accent)
                    .accessibilityLabel("Yükleme adımı")

                controls
            }

            if options.count > 1 {
                Picker("Plan", selection: $selected) {
                    ForEach(options.indices, id: \.self) { i in
                        Text(options[i].label ?? "Plan \(i + 1)").tag(i)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityLabel("Alternatif yerleşimler")
            } else if canReplan && total > 0 {
                Button {
                    Task { await fetchAlternatives() }
                } label: {
                    Text("Başka yerleşim göster")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(replanning)
            }

            if !plan.cabin.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(plan.cabin) { c in
                        Label("\(c.itemName) kabine alındı" + (c.cabinPlace.map { ": \($0)" } ?? ""), systemImage: "car.side")
                            .font(.caption)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            if !plan.unplaced.isEmpty {
                // 15.12: küçük kayan alan yerine ilk sığmayan eşyanın kartı; hepsi ayrı bir sayfada rahatça okunur
                unplacedCard(0)
                if plan.unplaced.count > 1 {
                    Button { showUnplaced = true } label: {
                        Text("Sığmayan \(plan.unplaced.count) eşyanın hepsini gör")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .padding()
        .brandBar()
    }

    /// Eşya işaretleri düz yazı (listedeki gibi): dikkat isteyenler temanın uyarı renginde, diğerleri ikincil renkte
    private func marksText(_ marks: [ItemMark]) -> Text {
        marks.enumerated().reduce(Text("")) { acc, e in
            let t = Text((e.offset > 0 ? " · " : "") + e.element.label)
            switch e.element {
            case .fragile, .fragileLight, .fragileCareful, .heavy: return Text("\(acc)\(t.foregroundStyle(Brand.accent).fontWeight(.semibold))")
            default: return Text("\(acc)\(t.foregroundStyle(.secondary))")
            }
        }
    }

    /// İmza dokunuş (15.12): doluluk halkası — planın sonucu tek bakışta
    private var fillRing: some View {
        let u = min(max(plan.volumeUtilization, 0), 1)
        return HStack(spacing: 8) {
            ZStack {
                Circle().stroke(Color.secondary.opacity(0.2), lineWidth: 5)
                Circle()
                    .trim(from: 0, to: u)
                    .stroke(Brand.greenDeep, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("%\(Int((u * 100).rounded()))")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .monospacedDigit()
            }
            .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 1) {
                Text("dolu")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                // 16.12: kalan yer (yaklaşık; bagajın kutu hacmine göre)
                Text("≈ \(Int((plan.trunk.W * plan.trunk.D * plan.trunk.H / 1000 * (1 - u)).rounded())) L boş")
                    .font(.caption)
                    .fontDesign(.rounded)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Bagaj yüzde \(Int((u * 100).rounded())) dolu")
    }

    @ViewBuilder private func unplacedCard(_ i: Int) -> some View {
        if plan.unplaced.indices.contains(i) {
            let name = plan.unplaced[i]
            suggestionCard(name: name,
                           suggestion: plan.suggestions.first { $0.itemName == name },
                           itemId: plan.unplacedIds.indices.contains(i) ? plan.unplacedIds[i] : nil)
        }
    }

    // MARK: - Plan değiştirme (9.12)

    /// Planı ekrana yükler: 3B sahne baştan kurulur, plan tamamı gösterilir
    private func load(_ p: PackPlan) {
        playing = false
        picked = nil
        plan = p
        let (s, cam) = TrunkSceneBuilder.makeScene(p)
        scene = s
        camera = cam
        homeTransform = cam.transform
        step = p.boxes.count
        TrunkSceneBuilder.show(scene: s, plan: p, upTo: step, animation: nil)
        viewID += 1
    }

    private var canReplan: Bool { !items.isEmpty && PackService(address: serverAddress) != nil }

    /// Dokunulan eşyanın altında: adı + "Yerini değiştir" menüsü
    private func pickBar(_ b: PlannedBox) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(b.step). \(b.name)").font(.subheadline.bold()).lineLimit(1)
                if let id = b.itemId, let g = guidance[id], !g.notes.isEmpty {
                    Text(g.notes.joined(separator: " · ")).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer(minLength: 6)
            if canReplan, let id = b.itemId {
                Menu {
                    Section("Bu eşya nereye gitsin?") {
                        Button { guide(id, b, .front) } label: { Label("Daha öne (kapağa doğru)", systemImage: "arrow.down") }
                        Button { guide(id, b, .back) } label: { Label("Daha arkaya (koltuğa doğru)", systemImage: "arrow.up") }
                        Button { guide(id, b, .left) } label: { Label("Daha sola", systemImage: "arrow.left") }
                        Button { guide(id, b, .right) } label: { Label("Daha sağa", systemImage: "arrow.right") }
                        if b.z > 1 {
                            Button { guide(id, b, .lower) } label: { Label("Daha alta", systemImage: "arrow.down.to.line") }
                        }
                        Button { guide(id, b, .higher) } label: { Label("Daha üste", systemImage: "arrow.up.to.line") }
                    }
                    Button { guide(id, b, .notHere) } label: { Label("Bu konuma koyma", systemImage: "nosign") }
                    Button(role: .destructive) { guide(id, b, .cabin) } label: {
                        Label("Bagaja koyma, kabine alacağım", systemImage: "car.side")
                    }
                    if guidance[id] != nil {
                        Button { clearGuidance(id) } label: { Label("Yönlendirmeyi kaldır", systemImage: "arrow.uturn.backward") }
                    }
                } label: {
                    Label("Yerini değiştir", systemImage: "arrow.up.and.down.and.arrow.left.and.right")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(Brand.greenDeep)                       // ana eylem düğmeleri hep su yeşili
                .foregroundStyle(Brand.onAction)
                .disabled(replanning)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func changeBanner(_ note: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "arrow.triangle.2.circlepath").foregroundStyle(.tint)
            Text(note).font(.caption).frame(maxWidth: .infinity, alignment: .leading)
            if !history.isEmpty {
                Button("Geri al") { undoGuidance() }.font(.caption.bold())
            }
            Button { changeNote = nil } label: { Image(systemName: "xmark").font(.caption) }
                .buttonStyle(.plain)
        }
        .padding(10)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private enum Move { case front, back, left, right, lower, higher, notHere, cabin }

    /// Yönlendirmeyi kaydeder ve yeniden planlar. Bölge eşyanın merkezine (x, y) ya da tabanına (z) uygulanır;
    /// "daha öne" = merkezi şimdikinden en az 10 cm ileride (ağız tarafı).
    private func guide(_ id: String, _ b: PlannedBox, _ m: Move) {
        var g = guidance[id] ?? ItemGuidance()
        let cx = b.x + b.dx / 2, cy = b.y + b.dy / 2, big = 1e6, delta = 10.0
        switch m {
        case .front: g.zone.append(.init(axis: "y", lo: cy + delta, hi: big)); g.notes.append("daha önde")
        case .back: g.zone.append(.init(axis: "y", lo: -big, hi: cy - delta)); g.notes.append("daha arkada")
        case .left: g.zone.append(.init(axis: "x", lo: -big, hi: cx - delta)); g.notes.append("daha solda")
        case .right: g.zone.append(.init(axis: "x", lo: cx + delta, hi: big)); g.notes.append("daha sağda")
        case .lower: g.zone.append(.init(axis: "z", lo: -big, hi: b.z - 1)); g.notes.append("daha altta")
        case .higher: g.zone.append(.init(axis: "z", lo: b.z + 5, hi: big)); g.notes.append("daha üstte")
        case .notHere: g.avoid.append([b.x, b.y, b.z, b.dx, b.dy, b.dz]); g.notes.append("eski yerinde değil")
        case .cabin: g.cabin = true; g.notes.append("kabinde")
        }
        var next = guidance
        next[id] = g
        Task { await replan(with: next, focusId: id, focusName: b.name, cabin: m == .cabin) }
    }

    /// Sığmayan eşya "bu bagajda olmalı": öncelikli yapılıp yeniden planlanır; gerekirse başka eşya dışarıda kalır
    private func mustFit(_ id: String, _ name: String) {
        var g = guidance[id] ?? ItemGuidance()
        g.mustFit = true
        g.notes.append("mutlaka bagajda")
        var next = guidance
        next[id] = g
        onMustFit?(id)
        Task { await replan(with: next, focusId: id, focusName: name, mustFit: true) }
    }

    private func clearGuidance(_ id: String) {
        var next = guidance
        next[id] = nil
        Task { await replan(with: next, focusId: nil, focusName: nil) }
    }

    private func undoGuidance() {
        guard let last = history.popLast() else { return }
        let (p, opts, g) = last
        guidance = g
        options = opts
        selected = 0
        changeNote = nil
        load(p)
    }

    /// Yönlendirmelerle yeniden planlar; diğer eşyalar mümkün olduğunca yerinde kalır (sunucu önceki plana en
    /// benzeyeni seçer). Sonra ne değiştiği kısaca söylenir.
    private func replan(with next: [String: ItemGuidance], focusId: String?, focusName: String?,
                        cabin: Bool = false, mustFit: Bool = false) async {
        guard let svc = PackService(address: serverAddress) else { return }
        replanning = true
        defer { replanning = false }
        let old = plan
        do {
            let new = try await svc.pack(items: items, trunk: plan.trunk, guidance: next, previous: old)
            history.append((old, options, guidance))
            guidance = next
            var main = new
            main.alternatives = []
            options = [main] + new.alternatives
            selected = 0
            load(main)
            changeNote = Self.describeChange(from: old, to: main, focusId: focusId, focusName: focusName,
                                             cabin: cabin, mustFit: mustFit)
        } catch {
            replanError = error.localizedDescription
        }
    }

    /// Aynı derecede iyi ama farklı yerleşimler ister (yalnız kullanıcı isteyince: ~1-1,5 s ek sürer)
    private func fetchAlternatives() async {
        guard let svc = PackService(address: serverAddress) else { return }
        replanning = true
        defer { replanning = false }
        do {
            let new = try await svc.pack(items: items, trunk: plan.trunk, guidance: guidance, alternatives: 2,
                                         previous: plan)
            var main = new
            main.alternatives = []
            main.label = "Önerilen"
            if new.alternatives.isEmpty {
                changeNote = "Bu eşyalarla, aynı sayıda eşyayı sığdıran belirgin farklı bir yerleşim bulunamadı. "
                    + "Bir eşyaya dokunup \"Yerini değiştir\" ile kendin yönlendirebilirsin."
                return
            }
            options = [main] + new.alternatives
            selected = 0
            if main != plan { load(main) }
            changeNote = "\(new.alternatives.count) farklı yerleşim bulundu. Üstteki seçimden aralarında geçebilirsin."
        } catch {
            replanError = error.localizedDescription
        }
    }

    /// "Market kolisi öne alındı. 2 eşyanın yeri değişti. Ayakkabı kutusu artık sığmıyor."
    /// "Market kolisi yeni yerine kondu. 2 eşyanın yeri değişti. Ayakkabı kutusu artık sığmıyor."
    /// Eşyalar KİMLİKLE karşılaştırılır (listede aynı adlı iki eşya olabilir: iki "Market kolisi").
    static func describeChange(from old: PackPlan, to new: PackPlan, focusId: String?, focusName: String?,
                               cabin: Bool = false, mustFit: Bool = false) -> String {
        func centers(_ p: PackPlan) -> [String: (Double, Double, Double)] {
            var d: [String: (Double, Double, Double)] = [:]
            for b in p.boxes { if let id = b.itemId { d[id] = (b.x + b.dx / 2, b.y + b.dy / 2, b.z + b.dz / 2) } }
            return d
        }
        var names: [String: String] = [:]
        for p in [old, new] {
            for b in p.boxes { if let id = b.itemId { names[id] = b.name } }
            for (i, id) in p.unplacedIds.enumerated() where p.unplaced.indices.contains(i) { names[id] = p.unplaced[i] }
        }
        let a = centers(old), b = centers(new)
        var moved = 0
        for (id, p) in a where id != focusId {
            if let q = b[id], ((p.0 - q.0) * (p.0 - q.0) + (p.1 - q.1) * (p.1 - q.1) + (p.2 - q.2) * (p.2 - q.2)).squareRoot() > 5 {
                moved += 1
            }
        }
        let oldOut = Set(old.unplacedIds), newOut = Set(new.unplacedIds)
        var parts: [String] = []
        if let id = focusId, let f = focusName {
            if mustFit {
                parts.append(newOut.contains(id) ? "\(f) öncelikli yapıldı ama yine sığmadı: bu bagaja göre çok büyük olabilir."
                                                 : "\(f) artık bagajda.")
            } else if cabin {
                parts.append("\(f) kabine alındı.")
            } else if newOut.contains(id) {
                parts.append("\(f) için istenen yerde boşluk bulunamadı; bagaja sığmadı.")
            } else {
                parts.append("\(f) yeni yerine kondu.")
            }
        }
        parts.append(moved == 0 ? "Başka eşyanın yeri değişmedi." : "\(moved) eşyanın daha yeri değişti.")
        let newly = new.unplacedIds.filter { !oldOut.contains($0) && $0 != focusId }.compactMap { names[$0] }
        if !newly.isEmpty {
            parts.append(mustFit ? "Yerine dışarıda kalan: " + newly.joined(separator: ", ") + "."
                                 : newly.joined(separator: ", ") + " artık sığmıyor.")
        }
        let back = old.unplacedIds.filter { !newOut.contains($0) && $0 != focusId }.compactMap { names[$0] }
        if !back.isEmpty { parts.append(back.joined(separator: ", ") + " artık sığıyor.") }
        return parts.joined(separator: " ")
    }

    // MARK: - Öneri kartı (H6)

    /// Sığmayan eşya (16.12 sadeleştirme): kırmızı zemin ve üçgen ikon yerine sade kart; temanın uyarı rengi
    private func suggestionCard(name: String, suggestion: PlanSuggestion?, itemId: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(name) sığmadı")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Brand.warning)
                Spacer(minLength: 6)
                if canReplan, let id = itemId, guidance[id]?.mustFit != true {
                    Button("Bu bagajda olmalı") { mustFit(id, name) }
                        .font(.caption.weight(.semibold))
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .disabled(replanning)
                }
            }
            if let place = suggestion?.cabinPlace {
                Text("Kabinde yeri var: \(place)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let removals = suggestion?.removals, !removals.isEmpty {
                Text("Sığması için şunlardan birini çıkarabilirsin:")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(removals, id: \.self) { r in
                    let cabin = r.removedCabinPlace.compactMap { $0 }
                    Text(r.removeNames.joined(separator: " + ")
                         + String(format: " (%.0f L)", r.removedVolumeL)
                         + (cabin.isEmpty ? "" : ", kabinde: " + cabin.joined(separator: ", ")))
                        .font(.caption)
                }
            } else if suggestion?.cabinPlace == nil {
                Text("Bagajda bunun için yer kalmadı. Kabine almayı ya da başka bir eşyayı çıkarmayı deneyebilirsin.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Brand.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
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
