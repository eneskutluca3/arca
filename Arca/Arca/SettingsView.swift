//
//  SettingsView.swift
//  Arca
//
//  Ayarlar: servis adresi (Mac) ve bagaj seçimi.
//

import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("serverAddress") private var serverAddress = ""
    @AppStorage("trunkPresetId") private var trunkPresetId = "vehicle:dacia-duster-3"
    @AppStorage("customW") private var customW = 100.0
    @AppStorage("customD") private var customD = 75.0
    @AppStorage("customH") private var customH = 50.0
    @AppStorage("customArch") private var customArch = 0.0
    @AppStorage("customName") private var customName = "Özel bagaj"
    @State private var showTrunkMeasure = false
    @State private var showAdvanced = false
    @AppStorage(AppearanceMode.storageKey) private var appearanceRaw = AppearanceMode.system.rawValue
    private var themeStore: ThemeStore { ThemeStore.shared }

    private var trunkTitle: String {
        if let v = selectedVehicle { return v.ad }
        if trunkPresetId == "custom" { return "Özel / kendi bagajım" }
        return TrunkPreset.all.first { $0.id == trunkPresetId }?.name ?? "Seç"
    }

    private var selectedVehicle: Vehicle? {
        guard trunkPresetId.hasPrefix("vehicle:") else { return nil }
        return VehicleCatalog.find(String(trunkPresetId.dropFirst("vehicle:".count)))
    }

    @State private var testState: TestState = .idle
    enum TestState: Equatable { case idle, testing, ok, failed(String) }

    /// Paint'teki kalem rengi gibi: daireye dokununca tema hemen uygulanır (16.12).
    private var themeDots: some View {
        HStack(spacing: 0) {
            // önce nötrler (Siyah beyaz, Grafit), sonra çubuktaki sırayla (Orman, Lacivert, Pembe)
            ForEach(AppTheme.allCases.sorted { ($0.onBar ? $0.hue : ($0.isNeutral ? -2 : -1)) < ($1.onBar ? $1.hue : ($1.isNeutral ? -2 : -1)) }) { th in
                let on = themeStore.isPreset && themeStore.theme == th
                Button {
                    withAnimation(.easeInOut(duration: 0.25)) { themeStore.choose(th) }
                } label: {
                    Group {
                        if th.isNeutral {
                            // yarısı siyah yarısı beyaz
                            Circle().fill(LinearGradient(stops: [.init(color: .black, location: 0.5),
                                                                 .init(color: .white, location: 0.5)],
                                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                                .overlay(Circle().stroke(Color.secondary.opacity(0.4), lineWidth: 1))
                        } else {
                            Circle().fill(th.dot)
                        }
                    }
                        .frame(width: 34, height: 34)
                        .padding(4)
                        .overlay(Circle().stroke(on ? Color.primary : .clear, lineWidth: 2))
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(th.title)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(.vertical, 2)
    }

    /// Renk çubuğu: tutamacı kaydırdığın yerdeki renkten tema üretilir ve hemen uygulanır. Hazır temalar
    /// yukarıdaki dairelerde; çubukta onlara ait işaret ya da "oturma" yok (16.12).
    private var hueBar: some View {
        // tema bilgisi GeometryReader'ın dışında okunur ki değişiklik her zaman izlensin (16.12)
        let current = themeStore.currentHue
        let thumb = themeStore.isPreset ? themeStore.theme.dot : ThemeGen.preview(current)
        let showThumb = !(themeStore.isPreset && !themeStore.theme.onBar)
        return GeometryReader { geo in
            let inset: CGFloat = 14
            let w = max(geo.size.width - inset * 2, 1)
            let stops = (0...24).map { ThemeGen.preview(Double($0) / 24) }
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(LinearGradient(colors: stops, startPoint: .leading, endPoint: .trailing))
                    .frame(width: w, height: 12)
                    .offset(x: inset)
                Circle()
                    .fill(thumb)
                    .frame(width: 26, height: 26)
                    .overlay(Circle().stroke(Color.white, lineWidth: 3))
                    .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
                    .offset(x: inset + current * w - 13)
                    .opacity(showThumb ? 1 : 0)
            }
            // hizalama solda: yoksa çubuk ortalanıp üstüne bir de kaydırma eklendiği için sağa kayıyordu
            .frame(width: geo.size.width, height: 34, alignment: .leading)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                themeStore.hue = min(max((v.location.x - inset) / w, 0), 0.999)
            })
        }
        .frame(height: 34)
        .accessibilityLabel("Tema rengi")
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                Section {
                    themeDots
                    hueBar
                    LabeledContent("Seçili", value: themeStore.title)
                    Picker("Görünüm", selection: $appearanceRaw) {
                        ForEach(AppearanceMode.allCases) { m in Text(m.title).tag(m.rawValue) }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Tema")
                } footer: {
                    Text("Bir renge dokun ya da çubukta kaydır; bütün uygulama o renge geçer.")
                }
                .listRowBackground(Brand.card)

                Section {
                    // 16.12: menünün yazısı SwiftUI metni; tema rengi başka yerlerdeki gibi anında değişir,
                    // yeniden kurma ve geçiş animasyonu yok
                    LabeledContent("Bagaj") {
                        Menu {
                            Picker("Bagaj", selection: $trunkPresetId) {
                                ForEach(TrunkPreset.all) { p in
                                    Text(p.name).tag(p.id)
                                }
                                Text("Özel / kendi bagajım").tag("custom")
                                if let v = selectedVehicle {
                                    Text(v.ad).tag(trunkPresetId)
                                }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Text(trunkTitle).lineLimit(1)
                                Image(systemName: "chevron.up.chevron.down").font(.caption.weight(.semibold))
                            }
                            .foregroundStyle(Brand.accent)
                        }
                    }
                    NavigationLink {
                        VehiclePickerView(selectedId: selectedVehicle?.id) { v in
                            trunkPresetId = "vehicle:" + v.id
                        }
                    } label: {
                        Label("Araç veritabanından seç (\(VehicleDatabase.shared.vehicles.count) model)",
                              systemImage: "car.fill")
                    }
                    Button {
                        showTrunkMeasure = true
                    } label: {
                        Label("Kendi bagajımı kamerayla ölç", systemImage: "camera.viewfinder")
                    }
                    if let v = selectedVehicle {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(v.olcuMetni) · \(v.kasaAdi) · \(v.yillar)")
                            Text(v.yukseklikAciklama)
                            Text(v.kaynakAciklama)
                            if let url = URL(string: v.kaynakURL) {
                                Link("Kaynağı aç", destination: url)
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    if trunkPresetId == "custom" {
                        HStack {
                            Text("Ad")
                            TextField("Özel bagaj", text: $customName)
                                .multilineTextAlignment(.trailing)
                        }
                        numberRow("Genişlik (en geniş yer)", $customW)
                        numberRow("Derinlik (taban)", $customD)
                        numberRow("Yükseklik (rafa kadar)", $customH)
                        numberRow("Davlumbaz kalınlığı (her yan)", $customArch)
                    } else if let p = TrunkPreset.find(trunkPresetId) {
                        Text(String(format: "%.0f × %.0f × %.0f cm · davlumbaz %.0f cm · %@", p.W, p.D, p.H, p.archThickness, p.note))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Bagaj")
                } footer: {
                    Text("Genişlik olarak davlumbazlar arasındaki en dar ölçü kullanılır; plan bu yüzden gerçekte sığmayan bir yerleşim önermez.")
                }
                .listRowBackground(Brand.card)
                // 16.12: servis adresi teknik bir ayar; kullanıcıyı yormasın diye en altta, kapalı "Gelişmiş" bölümünde
                Section {
                    DisclosureGroup("Yerleştirme servisi", isExpanded: $showAdvanced) {
                        TextField(PackService.defaultAddress, text: $serverAddress)
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        Button {
                            Task { await testConnection() }
                        } label: {
                            HStack {
                                Text("Bağlantıyı test et")
                                Spacer()
                                switch testState {
                                case .idle: EmptyView()
                                case .testing: ProgressView()
                                case .ok: Image(systemName: "checkmark.circle.fill").foregroundStyle(Brand.success)
                                case .failed: Image(systemName: "xmark.circle.fill").foregroundStyle(.red)
                                }
                            }
                        }
                        .disabled(testState == .testing)
                        if case .failed(let msg) = testState {
                            Text(msg).font(.caption).foregroundStyle(.red)
                        }
                        Text("Boş bırakılırsa \(PackService.defaultAddress) kullanılır. iPhone ve Mac aynı Wi-Fi'de olmalı.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Gelişmiş")
                }
                .listRowBackground(Brand.card)
                }
                .listRowBackground(Brand.card)
            }
            .brandListBackground()
            .klavyeKapatilabilir()
            .fullScreenCover(isPresented: $showTrunkMeasure) {
                TrunkMeasureView { d in
                    // en geniş yer ölçüldüyse bagaj o genişlikte, iki yanda davlumbaz (yan cepler)
                    let dar = Double((d.genislik * 10).rounded() / 10)
                    let genis = d.genislikMax.map { Double(($0 * 10).rounded() / 10) }
                    customW = genis ?? dar
                    customD = Double((d.uzunluk * 10).rounded() / 10)
                    customH = Double((d.yukseklik * 10).rounded() / 10)
                    customArch = genis.map { max(0, ($0 - dar) / 2) } ?? 0
                    customName = "Kendi bagajım (ölçüldü)"
                    trunkPresetId = "custom"
                    showTrunkMeasure = false
                } onCancel: {
                    showTrunkMeasure = false
                }
            }
            .navigationTitle("Ayarlar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } }
            }
        }
        // ayrı sayfa olduğu için tema rengi burada da verilir; böylece sayfadaki her öğe anında değişir
        .tint(Brand.accent)
        // Ayarlar ayrı bir sayfa olarak açıldığı için görünüm modu burada da uygulanır; yoksa sayfa kapanana
        // kadar eski modda kalıyordu (16.12)
        // görünüm pencere düzeyinde uygulanır: bu sayfa ve arkadaki ekran birlikte değişir
        .onChange(of: appearanceRaw) { _, new in AppearanceMode.apply(rawValue: new) }
    }

    private func numberRow(_ title: String, _ value: Binding<Double>) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0", value: value, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 90)
            Text("cm").foregroundStyle(.secondary)
        }
    }

    private func testConnection() async {
        guard let svc = PackService(address: serverAddress) else {
            testState = .failed(ServiceError.badURL.localizedDescription)
            return
        }
        testState = .testing
        do {
            testState = try await svc.health() ? .ok : .failed("Servis yanıt verdi ama beklenen değil.")
        } catch {
            testState = .failed(error.localizedDescription)
        }
    }

    /// Seçili bagajın şekli (ana ekran kullanır)
    static func selectedTrunk() -> TrunkShape {
        let d = UserDefaults.standard
        let id = d.string(forKey: "trunkPresetId") ?? "vehicle:dacia-duster-3"
        if id == "custom" {
            func v(_ k: String, _ def: Double) -> Double { d.object(forKey: k) == nil ? def : d.double(forKey: k) }
            let name = d.string(forKey: "customName") ?? "Özel bagaj"
            return TrunkPreset.shape(name: name.isEmpty ? "Özel bagaj" : name, W: v("customW", 100), D: v("customD", 75),
                                     H: v("customH", 50), arch: v("customArch", 0))
        }
        if id.hasPrefix("vehicle:"), let v = VehicleCatalog.find(String(id.dropFirst("vehicle:".count))) {
            return v.shape
        }
        return (TrunkPreset.find(id) ?? TrunkPreset.all[0]).shape
    }
}
