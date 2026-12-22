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

    /// Herkesle paylaşılmış kendi araçlarım (kimlikleri)
    private(set) var sharedIds: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "sharedVehicleIds") ?? [])

    func isShared(_ id: String) -> Bool { sharedIds.contains(id) }

    func markShared(_ id: String) {
        sharedIds.insert(id)
        UserDefaults.standard.set(Array(sharedIds), forKey: "sharedVehicleIds")
    }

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

/// Herkesin paylaştığı araçlar: sunucudan alınır, çevrimdışı da seçilebilsin diye telefonda önbelleklenir.
@MainActor @Observable
final class CommunityVehicleStore {
    static let shared = CommunityVehicleStore()

    private(set) var vehicles: [Vehicle] = []
    private(set) var lastError: String?
    /// Doğrulama durumu: id → (doğrulandı mı, onay sayısı)
    private(set) var verified: [String: Bool] = [:]
    private(set) var confirms: [String: Int] = [:]
    @ObservationIgnored private let url = URL.documentsDirectory.appending(path: "community_vehicles_cache.json")
    @ObservationIgnored private let statusURL = URL.documentsDirectory.appending(path: "community_status_cache.json")

    init() {
        if let data = try? Data(contentsOf: url), let v = try? JSONDecoder().decode([Vehicle].self, from: data) {
            vehicles = v
        }
        if let data = try? Data(contentsOf: statusURL), let s = try? JSONDecoder().decode([String: Bool].self, from: data) {
            verified = s
        }
    }

    func isVerified(_ id: String) -> Bool { verified[id] ?? false }

    /// Sunucudan gelen kaydın durumunu işler (paylaşım, onay, bildirim sonrası)
    func apply(_ dto: PackService.CommunityVehicleDTO) {
        guard let id = dto.id else { return }
        verified[id] = dto.durum == "dogrulandi"
        confirms[id] = dto.onay ?? 0
        if let data = try? JSONEncoder().encode(verified) { try? data.write(to: statusURL, options: .atomic) }
    }

    func remove(_ id: String) { vehicles.removeAll { $0.id == id } }

    func find(_ id: String) -> Vehicle? { vehicles.first { $0.id == id } }

    func search(_ text: String) -> [Vehicle] {
        let q = text.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return vehicles }
        return vehicles.filter {
            "\($0.ad) \($0.kasaAdi) \($0.yillar)".range(of: q, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }

    func refresh(address: String) async {
        guard let svc = PackService(address: address) else { return }
        do {
            let rows = try await svc.communityVehicles()
            rows.forEach(apply)
            vehicles = rows.map(\.vehicle).sorted { $0.ad.localizedCompare($1.ad) == .orderedAscending }
            lastError = nil
            if let data = try? JSONEncoder().encode(vehicles) { try? data.write(to: url, options: .atomic) }
        } catch {
            lastError = error.localizedDescription
        }
    }

    func insert(_ v: Vehicle) {
        if !vehicles.contains(where: { $0.id == v.id }) { vehicles.append(v) }
    }
}

/// Kendi + topluluk + gömülü araçlarda arama (seçili aracı bulmak için tek giriş noktası)
@MainActor
enum VehicleCatalog {
    static func find(_ id: String) -> Vehicle? {
        UserVehicleStore.shared.find(id) ?? CommunityVehicleStore.shared.find(id) ?? VehicleDatabase.shared.find(id)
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
    @State private var genislikMax: Double? = nil
    @State private var derinlik: Double? = nil
    @State private var yukseklik: Double? = nil
    @State private var hacim: Double? = nil
    @State private var rafVar = true
    @State private var showMeasure = false
    @State private var measured = false
    @State private var shareWithEveryone = false
    @State private var sharing = false
    @State private var shareError: String?
    @State private var shareWarnings: [String]?
    @State private var savedVehicle: Vehicle?
    @AppStorage("serverAddress") private var serverAddress = ""

    init(editing: Vehicle? = nil, onSaved: @escaping (Vehicle) -> Void) {
        self.editing = editing
        self.onSaved = onSaved
        if let v = editing {
            _marka = State(initialValue: v.marka)
            _model = State(initialValue: v.model)
            _kasa = State(initialValue: v.kasa)
            _yillar = State(initialValue: v.yillar)
            _genislik = State(initialValue: v.genislikDar)
            _genislikMax = State(initialValue: v.genislikMax)
            _derinlik = State(initialValue: v.uzunluk)
            _yukseklik = State(initialValue: v.yukseklik)
            _hacim = State(initialValue: v.hacim)
            _rafVar = State(initialValue: v.yukseklikTanimi != "bagaj_agzi")
            _measured = State(initialValue: v.kaynakTuru == "kendi_olcum")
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
        if let mx = genislikMax {
            if mx < w { return "En geniş yer, en dar yerden (genişlik) küçük olamaz." }
            if mx > w + 60 { return "En geniş yer, en dar yerden 60 cm'den fazla büyük olamaz." }
        }
        return nil
    }

    private var boxLitre: Double? {
        guard let w = genislik, let d = derinlik, let h = yukseklik else { return nil }
        return w * d * h / 1000
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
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
                .listRowBackground(Brand.card)

                Section {
                    Button {
                        showMeasure = true
                    } label: {
                        Label(measured ? "Kamerayla yeniden ölç" : "Bagajı kamerayla ölç",
                              systemImage: "camera.viewfinder")
                    }
                    numberRow("Genişlik", hint: "en dar yer", value: $genislik)
                    numberRow("En geniş yer", hint: "isteğe bağlı · davlumbazın önü/arkası", value: $genislikMax)
                    numberRow("Derinlik", hint: "tabanda", value: $derinlik)
                    numberRow("Yükseklik", hint: rafVar ? "rafın altına" : "ağzın üstüne", value: $yukseklik)
                    Toggle("Bagaj rafı (pandizot) var", isOn: $rafVar)
                    numberRow("Hacim", hint: "isteğe bağlı", value: $hacim, unit: "L")
                } header: {
                    Text("Bagaj ölçüleri")
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("• Genişlik: iki yandaki tekerlek davlumbazı arası (en dar yer).")
                        Text("• En geniş yer: davlumbazın önünde ya da arkasındaki yan ceplerle birlikte genişlik. Girersen planda o yan cepler de kullanılır.")
                        Text("• Derinlik: arka koltuk sırtından bagaj ağzına, tabandan.")
                        Text("• Yükseklik: tabandan bagaj rafının altına; raf yoksa bagaj ağzının üst kenarına.")
                        if let l = boxLitre {
                            Text(String(format: "Bu ölçülerle kutu hacmi ≈ %.0f L.", l)).padding(.top, 2)
                        }
                    }
                }
                .listRowBackground(Brand.card)

                if let p = problem, marka.isEmpty == false || genislik != nil {
                    Section { Label(p, systemImage: "exclamationmark.triangle").foregroundStyle(Brand.warning) }
                    .listRowBackground(Brand.card)
                }

                Section {
                    if let v = editing, UserVehicleStore.shared.isShared(v.id) {
                        Label("Herkesle paylaşıldı", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(Brand.success)
                    } else {
                        Toggle(isOn: $shareWithEveryone) {
                            Label("Herkesle paylaş", systemImage: "person.2.fill")
                        }
                    }
                    if shareWithEveryone && !measured && hacim == nil {
                        Label("Herkesle paylaşmak için bagajı kamerayla ölç ya da üreticinin verdiği bagaj hacmini (L) gir.",
                              systemImage: "exclamationmark.triangle")
                            .font(.footnote)
                            .foregroundStyle(Brand.warning)
                    }
                } footer: {
                    Text("Kapalıysa araç yalnız bu telefonda kalır. Açarsan araç, uygulamadaki araç listesine (markasının altına) eklenir; herkes görüp seçebilir. Adın ya da hesabın paylaşılmaz.\n\nYanlış ölçüler herkesi etkilediği için paylaşırken ölçüler kontrol edilir. Araç önce \"Doğrulanmadı\" görünür; aynı araca sahip başka biri onaylayınca \"Doğrulandı\" olur.")
                }
                .listRowBackground(Brand.card)
                }
                .listRowBackground(Brand.card)
            }
            .brandListBackground()
            .klavyeKapatilabilir()
            .navigationTitle(editing == nil ? "Aracımı ekle" : "Aracı düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    if sharing {
                        ProgressView()
                    } else {
                        Button("Kaydet") { Task { await save() } }
                            .fontWeight(.semibold)
                            .disabled(problem != nil)
                    }
                }
            }
            .alert("Araç kaydedildi ama paylaşılamadı", isPresented: Binding(get: { shareError != nil },
                                                                              set: { if !$0 {
                shareError = nil
                if let sv = savedVehicle { onSaved(sv) }
                dismiss()
            } })) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text((shareError ?? "") + "\n\nAraç telefonunda kayıtlı. Sonra düzenleme ekranından tekrar paylaşabilirsin.")
            }
            .alert("Ölçüler tutarsız görünüyor", isPresented: Binding(get: { shareWarnings != nil },
                                                                     set: { if !$0 { shareWarnings = nil } })) {
                Button("Yine de paylaş") {
                    if let v = savedVehicle { Task { await share(v, acceptWarnings: true) } }
                }
                Button("Paylaşma", role: .cancel) {
                    if let v = savedVehicle { onSaved(v) }
                    dismiss()
                }
            } message: {
                Text((shareWarnings ?? []).joined(separator: "\n\n")
                     + "\n\nÖlçülerinden eminsen yine de paylaşabilirsin; araç \"Doğrulanmadı\" olarak görünür. "
                     + "Emin değilsen \"Paylaşma\"ya bas, ölçülerini kontrol edip sonra paylaş. Araç telefonunda kayıtlı.")
            }
            .fullScreenCover(isPresented: $showMeasure) {
                TrunkMeasureView { d in
                    genislik = (Double(d.genislik) * 10).rounded() / 10
                    if let mx = d.genislikMax { genislikMax = (Double(mx) * 10).rounded() / 10 }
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

    private func save() async {
        guard problem == nil, let w = genislik, let d = derinlik, let h = yukseklik else { return }
        let v = Vehicle(
            id: editing?.id ?? "user-" + UUID().uuidString.prefix(8).lowercased(),
            marka: marka.trimmingCharacters(in: .whitespaces),
            model: model.trimmingCharacters(in: .whitespaces),
            kasa: kasa,
            yillar: yillar.trimmingCharacters(in: .whitespaces),
            uzunluk: d, genislikDar: w, genislikMax: genislikMax, yukseklik: h,
            yukseklikTanimi: rafVar ? "raf_alti" : "bagaj_agzi",
            hacim: hacim, kaynakTuru: measured ? "kendi_olcum" : "kullanici", kaynakURL: "",
            notlar: measured ? "Kamerayla ölçüldü" : "Kullanıcı girdi")
        UserVehicleStore.shared.save(v)          // her durumda önce telefona kaydedilir
        savedVehicle = v
        if shareWithEveryone {
            await share(v, acceptWarnings: false)
            return
        }
        onSaved(v)
        dismiss()
    }

    /// Herkesle paylaşır. Ret → açıklamalı uyarı; tutarsızlık → kullanıcıya sorulur ("Yine de paylaş").
    private func share(_ v: Vehicle, acceptWarnings: Bool) async {
        guard let svc = PackService(address: serverAddress) else {
            shareError = "Sunucu adresi girilmemiş (Ayarlar)."
            return
        }
        sharing = true
        defer { sharing = false }
        do {
            let dto = try await svc.shareVehicle(v, acceptWarnings: acceptWarnings)
            UserVehicleStore.shared.markShared(v.id)
            CommunityVehicleStore.shared.insert(dto.vehicle)
            CommunityVehicleStore.shared.apply(dto)
        } catch CommunityShareError.warnings(let w) {
            shareWarnings = w
            return
        } catch {
            shareError = error.localizedDescription
            return
        }
        onSaved(v)
        dismiss()
    }
}
