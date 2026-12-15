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

    private var selectedVehicle: Vehicle? {
        guard trunkPresetId.hasPrefix("vehicle:") else { return nil }
        return VehicleCatalog.find(String(trunkPresetId.dropFirst("vehicle:".count)))
    }

    @State private var testState: TestState = .idle
    enum TestState: Equatable { case idle, testing, ok, failed(String) }

    private func themeRow(_ th: AppTheme) -> some View {
        HStack(spacing: 12) {
            // o anki görünümdeki küçük önizleme: zemin, kart, vurgu, düğme
            HStack(spacing: 0) {
                ForEach(Array(th.swatch.enumerated()), id: \.offset) { _, c in c }
            }
            .frame(width: 64, height: 30)
            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(.secondary.opacity(0.3)))
            VStack(alignment: .leading, spacing: 2) {
                Text(th.title).font(.body.weight(.semibold))
                Text(th.subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(2)
            }
            Spacer(minLength: 0)
            // işaret yeri her satırda hep ayrılır: seçince yazı alt satıra kaymaz (16.12)
            Image(systemName: "checkmark.circle.fill")
                .font(.title3)
                .foregroundStyle(Brand.accent)
                .opacity(themeStore.theme == th ? 1 : 0)
                .frame(width: 24)
        }
        .contentShape(Rectangle())
        .accessibilityAddTraits(themeStore.theme == th ? .isSelected : [])
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                Section {
                    ForEach(AppTheme.allCases) { th in
                        Button { withAnimation(.easeInOut(duration: 0.25)) { themeStore.theme = th } } label: { themeRow(th) }
                            .buttonStyle(.plain)
                    }
                    Picker("Görünüm", selection: $appearanceRaw) {
                        ForEach(AppearanceMode.allCases) { m in Text(m.title).tag(m.rawValue) }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Tema")
                } footer: {
                    Text("Logo ve eşya renkleri her temada aynı kalır.")
                }
                .listRowBackground(Brand.card)

                Section {
                    Picker("Bagaj", selection: $trunkPresetId) {
                        ForEach(TrunkPreset.all) { p in
                            Text(p.name).tag(p.id)
                        }
                        Text("Özel / kendi bagajım").tag("custom")
                        if let v = selectedVehicle {
                            Text(v.ad).tag(trunkPresetId)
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
