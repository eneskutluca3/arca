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
    @AppStorage("trunkPresetId") private var trunkPresetId = "demo-hatch"
    @AppStorage("customW") private var customW = 100.0
    @AppStorage("customD") private var customD = 75.0
    @AppStorage("customH") private var customH = 50.0
    @AppStorage("customArch") private var customArch = 0.0

    @State private var testState: TestState = .idle
    enum TestState: Equatable { case idle, testing, ok, failed(String) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("http://MacBook.local:8000", text: $serverAddress)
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
                            case .ok: Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                            case .failed: Image(systemName: "xmark.circle.fill").foregroundStyle(.red)
                            }
                        }
                    }
                    .disabled(serverAddress.isEmpty || testState == .testing)
                    if case .failed(let msg) = testState {
                        Text(msg).font(.caption).foregroundStyle(.red)
                    }
                } header: {
                    Text("Yerleştirme servisi")
                } footer: {
                    Text("Mac'te Terminal'de run_server.sh çalıştırınca adres ekrana yazılır. iPhone ve Mac aynı Wi-Fi'de olmalı.")
                }

                Section {
                    Picker("Bagaj", selection: $trunkPresetId) {
                        ForEach(TrunkPreset.all) { p in
                            Text(p.name).tag(p.id)
                        }
                        Text("Özel (ölçüleri ben gireceğim)").tag("custom")
                    }
                    if trunkPresetId == "custom" {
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
                    Text("Araç veritabanı (20+ model) ve kamerayla bagaj ölçme yakında.")
                }
            }
            .navigationTitle("Ayarlar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } }
            }
        }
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
        let id = d.string(forKey: "trunkPresetId") ?? "demo-hatch"
        if id == "custom" {
            func v(_ k: String, _ def: Double) -> Double { d.object(forKey: k) == nil ? def : d.double(forKey: k) }
            return TrunkPreset.shape(name: "Özel bagaj", W: v("customW", 100), D: v("customD", 75),
                                     H: v("customH", 50), arch: v("customArch", 0))
        }
        return (TrunkPreset.find(id) ?? TrunkPreset.all[0]).shape
    }
}
