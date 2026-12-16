//
//  ItemListView.swift
//  Arca
//
//  Ana ekran (2.12 yeniden tasarım):
//   • Üstte ARAÇ KARTI — planın en önemli girdisi; dokununca araç değişir.
//   • Ortada EŞYA LİSTESİ — her eşyanın türüne göre simgesi, ölçüsü, ağırlığı, hacmi ve renkli işaretleri
//     (3B sahnedeki rozetlerle aynı renkler: kırılgan kırmızı, dik mavi, ağır turuncu, yumuşak yeşil, öncelikli mor).
//   • Altta SABİT PLAN DÜĞMESİ — başparmağın rahat yetiştiği yerde, liste ne kadar uzun olursa olsun görünür;
//     üstünde eşyaların bagaja göre doluluk çubuğu.
//

import SwiftUI

struct ItemListView: View {
    @State private var store = ItemStore()
    @State private var library = ItemStore.library()     // kayıtlı eşyalarım
    @State private var showMeasure = false
    @State private var pendingDims: BoxDimensions?
    @State private var pendingSource: MeasureSource = .ar
    @State private var showPhotoMeasure = false
    @State private var editing: EditTarget?
    @AppStorage("serverAddress") private var serverAddress = ""
    @AppStorage("trunkPresetId") private var trunkPresetId = "vehicle:dacia-duster-3"
    @State private var showSettings = false
    @State private var planning = false
    @State private var planProgress: CGFloat = 0     // plan düğmesinin dolma oranı
    @State private var planResult: PackPlan?
    @State private var showPlan = false
    @State private var errorMessage: String?
    @State private var picker: ReadyList?          // hazır listeden seçerek ekleme

    /// Seçerek eklenebilen hazır eşya listeleri
    enum ReadyList: String, Identifiable {
        case demo, deney
        var id: String { rawValue }
    }

    struct EditTarget: Identifiable {
        let id = UUID()
        var item: PackItem
        var isNew: Bool
        var groupIDs: [UUID] = []        // "×n" satırı düzenleniyorsa gruptaki tüm eşyalar
    }

    // MARK: - Seçili bagaj

    private var trunk: TrunkShape {
        _ = trunkPresetId          // araç değişince yeniden hesaplansın
        return SettingsView.selectedTrunk()
    }

    private var selectedVehicle: Vehicle? {
        guard trunkPresetId.hasPrefix("vehicle:") else { return nil }
        return VehicleCatalog.find(String(trunkPresetId.dropFirst("vehicle:".count)))
    }

    /// Bagajın kutu hacmi (L) — plandaki "doluluk" da buna göre hesaplanır
    private var trunkLitre: Double { trunk.W * trunk.D * trunk.H / 1000 }

    private var fillRatio: Double { trunkLitre > 0 ? store.totalLitre / trunkLitre : 0 }

    // MARK: - Ekran

    var body: some View {
        NavigationStack {
            List {
                Group {
                Section { vehicleCard }
                .listRowBackground(Brand.card)

                if store.items.isEmpty {
                    Section { emptyState }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4))
                    Section {
                        emptyLink("Fotoğraftan ölç (A4 kâğıdı)") { showPhotoMeasure = true }
                        emptyLink("Elle ekle") { editing = EditTarget(item: PackItem(source: .manual), isNew: true) }
                        emptyLink("Kayıtlı eşyalarım") { picker = .deney }
                        emptyLink("Örnek eşyalar") { picker = .demo }
                    }
                    .listRowBackground(Brand.card)
                } else {
                    Section {
                        // 16.12: aynı eşyalar tek satırda "×n"; sola kaydır → bir tane sil, sağa kaydır → bir tane daha
                        ForEach(store.groups, id: \.first!.id) { g in
                            let it = g[0]
                            Button {
                                editing = EditTarget(item: it, isNew: false, groupIDs: g.map(\.id))
                            } label: {
                                row(it, count: g.count)
                            }
                            .tint(.primary)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) { store.removeOne(of: g) } label: {
                                    Label(g.count > 1 ? "Birini sil" : "Sil", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                Button { store.duplicate(it) } label: {
                                    Label("Bir tane daha", systemImage: "plus.square.on.square")
                                }
                                .tint(Brand.accent)
                            }
                            .contextMenu {
                                Button { store.duplicate(it) } label: { Label("Bir tane daha ekle", systemImage: "plus") }
                                if g.count > 1 {
                                    Button { store.removeOne(of: g) } label: { Label("Bir tane çıkar", systemImage: "minus") }
                                }
                                Button(role: .destructive) { store.removeGroup(g) } label: {
                                    Label(g.count > 1 ? "Hepsini sil (\(g.count))" : "Sil", systemImage: "trash")
                                }
                            }
                        }
                    } header: {
                        HStack {
                            Text("Eşyalar")
                            Spacer()
                            Text("\(store.items.count) eşya"
                                 + (store.totalKg > 0 ? String(format: " · %.0f kg", store.totalKg) : ""))
                                .monospacedDigit()
                                .fontDesign(.rounded)
                        }
                    }
                    .listRowBackground(Brand.card)
                }
                }
                .listRowBackground(Brand.card)
            }
            .brandListBackground()
            .listStyle(.insetGrouped)
            .navigationTitle("Bagajım")
            .toolbar { toolbarContent }
            .safeAreaInset(edge: .bottom) { planBar }
            .fullScreenCover(isPresented: $showMeasure, onDismiss: openFormForMeasurement) {
                MeasureView(
                    onComplete: { dims in
                        pendingDims = dims
                        pendingSource = .ar
                        showMeasure = false
                    },
                    onCancel: { showMeasure = false }
                )
            }
            .fullScreenCover(isPresented: $showPhotoMeasure, onDismiss: openFormForMeasurement) {
                PhotoMeasureView { dims in
                    pendingDims = dims
                    pendingSource = .a4
                    showPhotoMeasure = false
                } onCancel: {
                    showPhotoMeasure = false
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .sheet(item: $picker) { list in
                switch list {
                case .demo:
                    ItemPickerSheet(title: "Örnek eşyalar", note: nil, items: ItemStore.demoItems) { store.addCopies($0) }
                case .deney:
                    ItemPickerSheet(title: "Kayıtlı eşyalarım",
                                    note: "Kamerayla, fotoğrafla ya da elle eklediğin her eşya burada saklanır; listeden silsen de kalır. Kaldırmak için sola kaydır.",
                                    items: library.items,
                                    onDelete: { library.remove(id: $0.id) }) { store.addCopies($0) }
                }
            }
            .navigationDestination(isPresented: $showPlan) {
                if let p = planResult {
                    PlanView(plan: p, items: store.items) { id in
                        // "bu bagajda olmalı" → listede de "Mutlaka bagaja" işaretlensin (sonraki planlarda da geçerli)
                        if var it = store.items.first(where: { $0.id.uuidString == id }), !it.oncelikli {
                            it.oncelikli = true
                            store.update(it)
                        }
                    }
                }
            }
            .alert("Plan oluşturulamadı", isPresented: Binding(get: { errorMessage != nil },
                                                               set: { if !$0 { errorMessage = nil } })) {
                Button("Ayarlar") { showSettings = true }
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
            .sheet(item: $editing) { target in
                ItemFormView(item: target.item, isNew: target.isNew) { saved in
                    if target.isNew { store.add(saved); library.remember(saved) }
                    else if target.groupIDs.count > 1 { store.updateGroup(target.groupIDs, with: saved) }
                    else { store.update(saved) }
                }
            }
        }
    }

    // MARK: - Araç kartı

    private var vehicleCard: some View {
        NavigationLink {
            VehiclePickerView(selectedId: selectedVehicle?.id) { v in
                trunkPresetId = "vehicle:" + v.id
            }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "car.side.fill")
                    .font(.title2)
                    .foregroundStyle(Brand.accent)
                    .frame(width: 34)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(trunk.name)
                        .font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(vehicleSubtitle)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    // 16.12: doluluk araç kartında (bagajın bilgisi): çubuk + yüzde + litre
                    if !store.items.isEmpty {
                        // renk GeometryReader'ın dışında okunur: içeride okunan tema rengi değişikliği izlenmiyor,
                        // çubuk uygulama kapanana kadar eski renkte kalıyordu (16.12)
                        let barColor = fillColor
                        HStack(spacing: 12) {
                            GeometryReader { g in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color(.systemGray5))
                                    Capsule().fill(barColor)
                                        .frame(width: g.size.width * min(1, fillRatio))
                                }
                            }
                            .frame(height: 5)
                            VStack(alignment: .trailing, spacing: 0) {
                                Text("%\(Int((fillRatio * 100).rounded())) dolu")
                                    .font(.headline.monospacedDigit())
                                    .foregroundStyle(fillRatio > 1 ? Brand.warning : .primary)
                                Text(String(format: "%.0f / %.0f L", store.totalLitre, trunkLitre))
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.top, 6)
                        .accessibilityElement(children: .combine)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 4)
        }
    }

    private var vehicleSubtitle: String {
        let dims = store.items.isEmpty
            ? String(format: "%.0f×%.0f×%.0f cm · %.0f L", trunk.W, trunk.D, trunk.H, trunkLitre)
            : String(format: "%.0f×%.0f×%.0f cm", trunk.W, trunk.D, trunk.H)
        if let v = selectedVehicle { return "\(v.kasaAdi) · \(dims)" }
        return dims
    }

    // MARK: - Boş durum

    private var emptyState: some View {
        // 16.12 sadeleştirme: büyük logo ve 4 karo yerine başlık + tek ana düğme; diğer yollar altta sade satırlar
        VStack(spacing: 6) {
            Text("Henüz eşya yok")
                .font(.title2.weight(.bold))
            Text("Eşyalarını ölç ya da kayıtlılardan seç; en uygun yerleşimi Arca bulsun.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                showMeasure = true
            } label: {
                Text("Kamerayla ölç")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 2)
            }
            .buttonStyle(.borderedProminent)
            .tint(Brand.greenDeep)
            .foregroundStyle(Brand.onAction)
            .controlSize(.large)
            .padding(.top, 14)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 24)
        .padding(.bottom, 4)
    }

    private func emptyLink(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title).foregroundStyle(Brand.accent)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
    }

    // MARK: - Alttaki sabit plan çubuğu

    private var fillColor: Color {
        // normalde temanın vurgusu açık tonda; dolmaya yakınken aynı rengin koyu, dolu hâli (16.12)
        if fillRatio > 0.85 { return Brand.warning }
        return Brand.accent.opacity(0.55)
    }

    private var planBar: some View {
        VStack(spacing: 10) {
            Button {
                guard !planning else { return }          // hesaplanırken ikinci dokunuş yok sayılır
                Task { await makePlan() }
            } label: {
                // İki durum üst üste, ikisi de kendi içinde ortalı → geçişte yazı kaymaz; düğme mavi kalır
                ZStack {
                    HStack(spacing: 10) {
                        Image(systemName: "shippingbox.and.arrow.backward.fill")
                        Text("Yerleştirme planını oluştur")
                    }
                    .opacity(planning ? 0 : 1)
                    .scaleEffect(planning ? 0.96 : 1)
                    HStack(spacing: 10) {
                        Image(systemName: "cube.transparent")
                        Text("En iyi yerleşim aranıyor…")
                    }
                    .opacity(planning ? 1 : 0)
                    .scaleEffect(planning ? 1 : 1.04)
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .animation(.easeInOut(duration: 0.22), value: planning)
            }
            .buttonStyle(.borderedProminent)
            .tint(Brand.greenDeep)                       // ana eylem: logodaki bavulun yeşili
            .foregroundStyle(Brand.onAction)
            .controlSize(.large)
            .buttonBorderShape(.roundedRectangle(radius: 14))
            // Arama ~2 s sürer (H2 süre sınırı): düğmenin içi soldan sağa dolar, "ne kadar kaldı" görünür (15.12)
            .overlay(alignment: .leading) {
                let progressColor = Brand.onAction.opacity(0.18)   // tema değişince yenilensin diye dışarıda
                GeometryReader { g in
                    Rectangle()
                        .fill(progressColor)
                        .frame(width: g.size.width * planProgress)
                }
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .allowsHitTesting(false)
                .opacity(planning ? 1 : 0)
            }
            .disabled(store.items.isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .brandBar()
    }

    // MARK: - Araç çubuğu

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Menu {
                Button {
                    showSettings = true
                } label: {
                    Label("Ayarlar", systemImage: "gearshape")
                }
                Divider()
                Button {
                    planResult = .demo
                    showPlan = true
                } label: {
                    Label("Örnek plan (demo)", systemImage: "cube.transparent")
                }
                ShareLink(item: store.h1ExportURL()) {
                    Label("Ölçüm verisini paylaş (H1)", systemImage: "square.and.arrow.up")
                }
                .disabled(!store.items.contains { $0.source.isMeasured })
                if !store.items.isEmpty {
                    Divider()
                    Button(role: .destructive) {
                        store.removeAll()
                    } label: {
                        // ikon da kırmızı: menüde tema rengi ikonu boyuyordu (16.12)
                        Label {
                            Text("Tüm eşyaları sil")
                        } icon: {
                            Image(uiImage: UIImage(systemName: "trash")?
                                .withTintColor(.systemRed, renderingMode: .alwaysOriginal) ?? UIImage())
                        }
                    }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
        }
        // Üst çubuğun ortasında ARCA yazısı (14.12, Enes'in tasarımı)
        ToolbarItem(placement: .principal) {
            Image("ArcaYazi")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(height: 18)
                .foregroundStyle(Color(UIColor { $0.userInterfaceStyle == .dark
                    ? UIColor(red: 0.85, green: 0.90, blue: 0.98, alpha: 1)
                    : UIColor(red: 0.0, green: 0.12, blue: 0.31, alpha: 1) }))
                .accessibilityLabel("Arca")
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button {
                    showMeasure = true
                } label: {
                    Label("Kamerayla ölç", systemImage: "camera.viewfinder")
                }
                Button {
                    showPhotoMeasure = true
                } label: {
                    Label("Fotoğraftan ölç (A4 kâğıdı)", systemImage: "doc.viewfinder")
                }
                Button {
                    editing = EditTarget(item: PackItem(source: .manual), isNew: true)
                } label: {
                    Label("Elle ekle", systemImage: "keyboard")
                }
                Divider()
                Button {
                    picker = .demo
                } label: {
                    Label("Örnek eşyalardan seç", systemImage: "suitcase.rolling")
                }
                Button {
                    picker = .deney
                } label: {
                    Label("Kayıtlı eşyalarımdan seç", systemImage: "archivebox")
                }
            } label: {
                Image(systemName: "plus")
            }
        }
    }

    // MARK: - Eylemler

    /// Eşyaları servise gönderir, planı açar.
    private func makePlan() async {
        guard let svc = PackService(address: serverAddress) else {
            errorMessage = "Önce Ayarlar'dan servis adresini girin (Mac'te run_server.sh ekrana yazar)."
            return
        }
        planning = true
        planProgress = 0
        // Sabit hızla dolar (15.12): telefonda plan ~3 s'de gelir (hesaplama 2 s + ağ). Erken gelirse kalan kısım
        // hızla tamamlanır; geç gelirse çubuk %95'te bekler. Sona doğru yavaşlayan çubuk "takıldı" hissi veriyordu.
        withAnimation(.linear(duration: 3.0)) { planProgress = 0.95 }
        defer {
            planning = false
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { planProgress = 0 }         // bir sonraki aramada çubuk baştan başlasın (geri sarılmadan)
        }
        do {
            let result = try await svc.pack(items: store.items, trunk: trunk)
            // yanıt gelince çubuk tamamlanır, kullanıcı dolduğunu görür, sonra plan açılır
            withAnimation(.easeOut(duration: 0.2)) { planProgress = 1 }
            try? await Task.sleep(for: .milliseconds(250))
            planResult = result
            if result.unplaced.isEmpty { Haptics.success() } else { Haptics.warning() }
            showPlan = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Ölçüm ekranı kapanınca, ölçülen değerlerle formu aç.
    private func openFormForMeasurement() {
        guard let d = pendingDims else { return }
        pendingDims = nil
        let item = PackItem(en: round1(d.en), boy: round1(d.boy), yukseklik: round1(d.yukseklik), source: pendingSource)
        editing = EditTarget(item: item, isNew: true)
    }

    private func round1(_ v: Float) -> Double { (Double(v) * 10).rounded() / 10 }

    // MARK: - Satır

    private static func icon(for kind: ItemKind) -> String {
        switch kind {
        case .suitcase: "suitcase.rolling.fill"
        case .box: "shippingbox.fill"
        case .backpack: "backpack.fill"
        case .laptopBag: "laptopcomputer"
        case .duffel: "duffle.bag.fill"
        case .plasticBag: "bag.fill"
        case .bag: "bag.fill"
        case .generic: "cube.fill"
        }
    }

    private static func iconColor(for kind: ItemKind) -> Color {
        switch kind {
        // 16.12: temanın 4 renklik takımından (Arca'da: bavul yeşil, koli mavi, çanta lila, poşet gri-mavi)
        case .suitcase: Brand.kitSuitcase
        case .box: Brand.kitBox
        case .backpack, .duffel, .laptopBag: Brand.kitBag
        case .plasticBag, .bag: Brand.kitSoft
        case .generic: Color(.systemGray)
        }
    }

    /// Listede gösterilecek işaretler (3B'deki rozetlerle aynı renk ve simgeler)
    private static func marks(_ it: PackItem) -> [ItemMark] {
        var m: [ItemMark] = []
        if it.kirilgan || PackService.looksFragile(it.name) { m.append(.fragileMark(it.ustYukEtkin)) }
        if it.dikDurmali { m.append(.upright) }
        if it.agirlik >= 15 { m.append(.heavy) }
        if it.yumusakMi { m.append(.soft) }
        if it.oncelikli { m.append(.priority) }
        if it.erisimli { m.append(.access) }
        if it.sekilAlirEtkin { m.append(.shapeable) }
        return m
    }

    private static func shortLabel(_ m: ItemMark) -> String {
        switch m {
        case .fragile: "Kırılgan"
        case .fragileLight: "Kırılgan·hafif"
        case .fragileCareful: "Dikkatli"
        case .upright: "Dik"
        case .heavy: "Ağır"
        case .soft: "Yumuşak"
        case .squeezed: "Bastır"
        case .shapeable: "Şekil alır"
        case .priority: "Öncelikli"
        case .access: "Kapakta"
        }
    }

    /// Eşya satırı (16.12 sadeleştirme): renkli kare yok, ikon tek başına temanın eşya renginde;
    /// adet sağda sade sayı; işaretler ölçülerin yanında düz yazı (dikkat isteyenler temanın uyarı renginde).
    private func row(_ it: PackItem, count: Int = 1) -> some View {
        let kind = ItemKind.from(name: it.name)
        let ms = Self.marks(it)
        var detail = Text(String(format: "%.0f × %.0f × %.0f cm", it.en, it.boy, it.yukseklik)
                          + (it.agirlik > 0 ? String(format: " · %.1f kg", locale: .tr, it.agirlik) : ""))
        for m in ms {
            let label = Text(" · " + Self.shortLabel(m).lowercased(with: .tr))
            detail = detail + (Self.isCaution(m) ? label.foregroundColor(Brand.accent).fontWeight(.semibold) : label)
        }
        return HStack(spacing: 12) {
            Image(systemName: Self.icon(for: kind))
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(Brand.accent)        // 16.12: listede tek renk (temanın vurgusu); tür renkleri 3B planda
                .frame(width: 30)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(it.name.isEmpty ? "Adsız eşya" : it.name)
                    .font(.body)
                    .lineLimit(1)
                detail
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
            if count > 1 {
                Text("\(count)")
                    .font(.body.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("\(count) adet")
            }
        }
        .padding(.vertical, 2)
    }

    private static func isCaution(_ m: ItemMark) -> Bool {
        switch m {
        case .fragile, .fragileLight, .fragileCareful, .heavy: true
        default: false
        }
    }
}
