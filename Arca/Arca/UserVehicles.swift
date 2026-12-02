//
//  UserVehicles.swift
//  Arca
//
//  Kullanıcının kendi eklediği araçlar (3.12). Gömülü veritabanında (vehicles.sqlite) olmayan bir araç
//  için kullanıcı marka, model, kasa tipi ve bagaj ölçülerini girer (ya da kamerayla ölçer); araç
//  telefonda saklanır, araç listesinde "Benim araçlarım" bölümünde görünür ve seçilebilir.
//  Ölçüler, depodaki data/vehicles.csv biçiminde tek satır olarak paylaşılabilir → ortak veritabanına eklenebilir.
//

import SwiftUI

/// Kullanıcı araçları: Documents/user_vehicles.json
@MainActor @Observable
final class UserVehicleStore {
    static let shared = UserVehicleStore()

    private(set) var vehicles: [Vehicle] = []
    @ObservationIgnored private let url: URL

    init(filename: String = "user_vehicles.json") {
        url = URL.documentsDirectory.appending(path: filename)
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([Vehicle].self, from: data) {
            vehicles = decoded
        }
    }

    func find(_ id: String) -> Vehicle? { vehicles.first { $0.id == id } }

    /// Yeni araç ekler ya da aynı kimlikli aracı günceller
    func save(_ v: Vehicle) {
        if let i = vehicles.firstIndex(where: { $0.id == v.id }) { vehicles[i] = v } else { vehicles.append(v) }
        vehicles.sort { $0.ad.localizedCompare($1.ad) == .orderedAscending }
        persist()
    }

    func delete(_ id: String) {
        vehicles.removeAll { $0.id == id }
        persist()
    }

    func search(_ text: String) -> [Vehicle] {
        let q = text.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return vehicles }
        return vehicles.filter {
            "\($0.ad) \($0.kasaAdi) \($0.yillar)".range(of: q, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(vehicles) { try? data.write(to: url, options: .atomic) }
    }
}

/// Gömülü + kullanıcı araçlarında arama (seçili aracı bulmak için tek giriş noktası)
@MainActor
enum VehicleCatalog {
    static func find(_ id: String) -> Vehicle? {
        UserVehicleStore.shared.find(id) ?? VehicleDatabase.shared.find(id)
    }
}

extension Vehicle {
    var isUserAdded: Bool { id.hasPrefix("user-") }

    /// data/vehicles.csv biçiminde tek satır (ortak veritabanına önermek için)
    var csvLine: String {
        func f(_ v: Double?) -> String { v.map { String(format: "%.1f", $0) } ?? "" }
        func q(_ s: String) -> String { s.contains(",") || s.contains("\"") ? "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\"" : s }
        let slug = "\(marka)-\(model)".lowercased()
            .folding(options: .diacriticInsensitive, locale: Locale(identifier: "tr_TR"))
            .replacingOccurrences(of: " ", with: "-")
        let today = ISO8601DateFormatter.string(from: Date(), timeZone: .current, formatOptions: [.withFullDate])
        return [slug, q(marka), q(model), kasa, q(yillar), f(uzunluk), f(genislikDar), f(genislikMax), f(yukseklik),
                yukseklikTanimi, f(hacim), "kendi_olcum", "", today, q("Arca kullanıcısının ölçümü")].joined(separator: ",")
    }
}

// MARK: - Araç ekleme / düzenleme formu

struct AddVehicleView: View {
    /// Düzenlenecek araç (nil → yeni araç)
    let editing: Vehicle?
    let onSaved: (Vehicle) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var marka = ""
    @State private var model = ""
    @State private var kasa = "hatchback"
    @State private var yillar = ""
    @State private var genislik: Double? = nil
    @State private var derinlik: Double? = nil
    @State private var yukseklik: Double? = nil
    @State private var hacim: Double? = nil
    @State private var rafVar = true
    @State private var showMeasure = false
    @State private var measured = false

    init(editing: Vehicle? = nil, onSaved: @escaping (Vehicle) -> Void) {
        self.editing = editing
        self.onSaved = onSaved
        if let v = editing {
            _marka = State(initialValue: v.marka)
            _model = State(initialValue: v.model)
            _kasa = State(initialValue: v.kasa)
            _yillar = State(initialValue: v.yillar)
            _genislik = State(initialValue: v.genislikDar)
            _derinlik = State(initialValue: v.uzunluk)
            _yukseklik = State(initialValue: v.yukseklik)
            _hacim = State(initialValue: v.hacim)
            _rafVar = State(initialValue: v.yukseklikTanimi != "bagaj_agzi")
        }
    }

    private static let kasalar: [(String, String)] = [("hatchback", "Hatchback"), ("sedan", "Sedan"), ("suv", "SUV"),
                                                       ("station", "Station wagon"), ("mpv", "MPV / ticari")]

    /// Hata yoksa nil; varsa kullanıcıya gösterilecek kısa açıklama
    private var problem: String? {
        if marka.trimmingCharacters(in: .whitespaces).isEmpty || model.trimmingCharacters(in: .whitespaces).isEmpty {
            return "Marka ve model gerekli."
        }
        guard let w = genislik, let d = derinlik, let h = yukseklik else { return "Üç bagaj ölçüsü de gerekli." }
        if !(40...200).contains(w) { return "Genişlik 40-200 cm arasında olmalı." }
        if !(30...250).contains(d) { return "Derinlik 30-250 cm arasında olmalı." }
        if !(20...150).contains(h) { return "Yükseklik 20-150 cm arasında olmalı." }
        return nil
    }

    private var boxLitre: Double? {
        guard let w = genislik, let d = derinlik, let h = yukseklik else { return nil }
        return w * d * h / 1000
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Araç") {
                    TextField("Marka (ör. Fiat)", text: $marka)
                        .textInputAutocapitalization(.words)
                    TextField("Model (ör. Egea Cross)", text: $model)
                        .textInputAutocapitalization(.words)
                    Picker("Kasa tipi", selection: $kasa) {
                        ForEach(Self.kasalar, id: \.0) { Text($0.1).tag($0.0) }
                    }
                    TextField("Model yılı (isteğe bağlı, ör. 2021-)", text: $yillar)
                        .keyboardType(.numbersAndPunctuation)
                }

                Section {
                    Button {
                        showMeasure = true
                    } label: {
                        Label(measured ? "Kamerayla yeniden ölç" : "Bagajı kamerayla ölç",
                              systemImage: "camera.viewfinder")
                    }
                    numberRow("Genişlik", hint: "en dar yer", value: $genislik)
                    numberRow("Derinlik", hint: "tabanda", value: $derinlik)
                    numberRow("Yükseklik", hint: rafVar ? "rafın altına" : "ağzın üstüne", value: $yukseklik)
                    Toggle("Bagaj rafı (pandizot) var", isOn: $rafVar)
                    numberRow("Hacim", hint: "isteğe bağlı", value: $hacim, unit: "L")
                } header: {
                    Text("Bagaj ölçüleri")
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("• Genişlik: iki yandaki tekerlek davlumbazı arası (en dar yer).")
                        Text("• Derinlik: arka koltuk sırtından bagaj ağzına, tabandan.")
                        Text("• Yükseklik: tabandan bagaj rafının altına; raf yoksa bagaj ağzının üst kenarına.")
                        if let l = boxLitre {
                            Text(String(format: "Bu ölçülerle kutu hacmi ≈ %.0f L.", l)).padding(.top, 2)
                        }
                    }
                }

                if let p = problem, marka.isEmpty == false || genislik != nil {
                    Section { Label(p, systemImage: "exclamationmark.triangle").foregroundStyle(.orange) }
                }

                if let v = editing {
                    Section {
                        ShareLink(item: v.csvLine) {
                            Label("Ortak veritabanına öner (CSV satırı)", systemImage: "square.and.arrow.up")
                        }
                    } footer: {
                        Text("Bu satır, Arca'nın araç listesine (data/vehicles.csv) eklenebilir.")
                    }
                }
            }
            .navigationTitle(editing == nil ? "Aracımı ekle" : "Aracı düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") { save() }
                        .fontWeight(.semibold)
                        .disabled(problem != nil)
                }
            }
            .fullScreenCover(isPresented: $showMeasure) {
                TrunkMeasureView { d in
                    genislik = (Double(d.genislik) * 10).rounded() / 10
                    derinlik = (Double(d.uzunluk) * 10).rounded() / 10
                    yukseklik = (Double(d.yukseklik) * 10).rounded() / 10
                    measured = true
                    showMeasure = false
                } onCancel: {
                    showMeasure = false
                }
            }
        }
    }

    private func numberRow(_ title: String, hint: String, value: Binding<Double?>, unit: String = "cm") -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                Text(hint).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            TextField("-", value: value, format: .number.precision(.fractionLength(0...1)))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 80)
            Text(unit).foregroundStyle(.secondary)
        }
    }

    private func save() {
        guard problem == nil, let w = genislik, let d = derinlik, let h = yukseklik else { return }
        let v = Vehicle(
            id: editing?.id ?? "user-" + UUID().uuidString.prefix(8).lowercased(),
            marka: marka.trimmingCharacters(in: .whitespaces),
            model: model.trimmingCharacters(in: .whitespaces),
            kasa: kasa,
            yillar: yillar.trimmingCharacters(in: .whitespaces),
            uzunluk: d, genislikDar: w, genislikMax: nil, yukseklik: h,
            yukseklikTanimi: rafVar ? "raf_alti" : "bagaj_agzi",
            hacim: hacim, kaynakTuru: measured ? "kendi_olcum" : "kullanici", kaynakURL: "",
            notlar: measured ? "Kamerayla ölçüldü" : "Kullanıcı girdi")
        UserVehicleStore.shared.save(v)
        onSaved(v)
        dismiss()
    }
}
