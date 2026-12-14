//
//  PackService.swift
//  Arca
//
//  Mac'te çalışan Arca yerleştirme servisiyle (FastAPI) konuşur:
//  eşya listesini ve bagaj ölçülerini gönderir, yerleştirme planını alır.
//

import Foundation

enum ServiceError: LocalizedError {
    case badURL
    case unreachable(String)
    case server(Int)
    case decoding

    var errorDescription: String? {
        switch self {
        case .badURL:
            return "Sunucu adresi geçersiz. Ayarlar'dan kontrol edin (ör. http://MacBook.local:8000)."
        case .unreachable(let addr):
            return "Servise ulaşılamadı (\(addr)).\n\n• Mac'te servis çalışıyor mu? (run_server.sh)\n• iPhone ve Mac aynı Wi-Fi ağında mı?\n• Ayarlar'daki adres doğru mu?"
        case .server(let code):
            return "Servis bir hata döndürdü (kod \(code))."
        case .decoding:
            return "Servisin yanıtı anlaşılamadı. Uygulama ve servis sürümleri uyumlu mu?"
        }
    }
}

/// Topluluk paylaşımının sunucu tarafından reddi ya da uyarıları (3.12 doğrulama)
enum CommunityShareError: LocalizedError {
    case rejected(String)          // paylaşılamaz (ör. ölçü kasa tipine göre makul değil, ölçünün dayanağı yok)
    case warnings([String])        // tutarsızlık var; kullanıcı onaylarsa yine de paylaşılabilir

    var errorDescription: String? {
        switch self {
        case .rejected(let m): m
        case .warnings(let w): w.joined(separator: "\n")
        }
    }
}

struct PackService {
    /// Bu telefonun kimliği (rastgele, yalnız topluluk onayında "kendi aracını onaylayamaz" için kullanılır)
    static var deviceId: String {
        let d = UserDefaults.standard
        if let s = d.string(forKey: "arcaDeviceId") { return s }
        let s = UUID().uuidString
        d.set(s, forKey: "arcaDeviceId")
        return s
    }

    let baseURL: URL

    init?(address: String) {
        guard let url = PackService.url(from: address) else { return nil }
        baseURL = url
    }

    /// Ayarlarda adres girilmemişse kullanılan varsayılan: Enes'in Mac'inin ev ağındaki adresi
    /// (run_server.sh'in yazdığı IP). ".local" adı telefonda çözülemedi (14.12), IP doğrudan çalışır.
    static let defaultAddress = "http://192.168.1.200:8000"

    static func url(from address: String) -> URL? {
        var s = address.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.isEmpty { s = defaultAddress }
        if !s.lowercased().hasPrefix("http") { s = "http://" + s }
        while s.hasSuffix("/") { s.removeLast() }
        guard let url = URL(string: s), url.host != nil else { return nil }
        return url
    }

    /// Mac'e ulaşmanın bilinen yolları: girilen adres olmazsa sırayla bunlar denenir (14.12).
    static let fallbackAddresses = ["http://192.168.1.200:8000", "http://MacBook-Air-von-Enes.local:8000"]

    /// İsteği gönderir; bağlantı kurulamazsa aynı isteği yedek adreslerle tekrar dener.
    private func fetch(_ req: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await URLSession.shared.data(for: req)
        } catch let first as URLError {
            guard let url = req.url else { throw first }
            for alt in Self.fallbackAddresses {
                guard let base = URL(string: alt), base.host != url.host || base.port != url.port,
                      var c = URLComponents(url: url, resolvingAgainstBaseURL: false) else { continue }
                c.scheme = base.scheme; c.host = base.host; c.port = base.port
                guard let u = c.url else { continue }
                var r = req; r.url = u; r.timeoutInterval = min(req.timeoutInterval, 8)
                if let res = try? await URLSession.shared.data(for: r) { return res }
            }
            throw first
        }
    }

    /// Hata mesajına eklenen kısa teknik ayrıntı (ekran görüntüsünden sorunu anlamak için)
    static func detail(_ error: Error) -> String {
        if let u = error as? URLError { return " — hata \(u.errorCode): \(u.localizedDescription)" }
        return " — \(error.localizedDescription)"
    }

    private func request(_ path: String) -> URLRequest {
        var r = URLRequest(url: baseURL.appending(path: path))
        r.timeoutInterval = 15
        return r
    }

    /// Servis ayakta mı?
    func health() async throws -> Bool {
        do {
            let (data, resp) = try await fetch(request("health"))
            guard (resp as? HTTPURLResponse)?.statusCode == 200 else { return false }
            return String(decoding: data, as: UTF8.self).contains("ok")
        } catch {
            throw ServiceError.unreachable(baseURL.absoluteString + Self.detail(error))
        }
    }

    // MARK: - Topluluk araç listesi (3.12)

    /// Sunucudaki topluluk aracı kaydı (alan adları sunucuyla aynı)
    struct CommunityVehicleDTO: Codable {
        var id: String?
        var marka: String
        var model: String
        var kasa: String
        var yillar: String
        var uzunluk: Double
        var genislik_dar: Double
        var genislik_max: Double? = nil
        var yukseklik: Double
        var yukseklik_tanimi: String
        var hacim: Double?
        var olcum: String?
        var eklenme: String?
        var durum: String? = nil            // dogrulanmadi | dogrulandi
        var onay: Int? = nil                // bağımsız onay sayısı
        var cihaz: String? = nil            // yalnız gönderirken
        var uyarilari_kabul: Bool? = nil    // yalnız gönderirken

        var vehicle: Vehicle {
            Vehicle(id: id ?? "community-?", marka: marka, model: model, kasa: kasa, yillar: yillar,
                    uzunluk: uzunluk, genislikDar: genislik_dar, genislikMax: genislik_max, yukseklik: yukseklik,
                    yukseklikTanimi: yukseklik_tanimi, hacim: hacim, kaynakTuru: "topluluk", kaynakURL: "",
                    notlar: olcum == "kamera" ? "Topluluk: kamerayla ölçülmüş" : "Topluluk: elle girilmiş")
        }

        init(_ v: Vehicle) {
            marka = v.marka; model = v.model; kasa = v.kasa; yillar = v.yillar
            uzunluk = v.uzunluk; genislik_dar = v.genislikDar; genislik_max = v.genislikMax; yukseklik = v.yukseklik
            yukseklik_tanimi = v.yukseklikTanimi; hacim = v.hacim
            olcum = v.kaynakTuru == "kendi_olcum" ? "kamera" : "elle"
        }
    }

    /// Herkesin paylaştığı araçlar (doğrulama durumuyla)
    func communityVehicles() async throws -> [CommunityVehicleDTO] {
        let data: Data
        let resp: URLResponse
        do {
            (data, resp) = try await fetch(request("vehicles/community"))
        } catch {
            throw ServiceError.unreachable(baseURL.absoluteString + Self.detail(error))
        }
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            throw ServiceError.server((resp as? HTTPURLResponse)?.statusCode ?? 0)
        }
        guard let rows = try? JSONDecoder().decode([CommunityVehicleDTO].self, from: data) else { throw ServiceError.decoding }
        return rows
    }

    /// Sunucunun hata ayrıntısı: {"detail": "…"} ya da {"detail": {"uyarilar": [...]}}
    private static func detail(_ data: Data) -> (String?, [String]?) {
        struct S: Decodable { let detail: String }
        struct W: Decodable { struct D: Decodable { let uyarilar: [String] }; let detail: D }
        if let s = try? JSONDecoder().decode(S.self, from: data) { return (s.detail, nil) }
        if let w = try? JSONDecoder().decode(W.self, from: data) { return (nil, w.detail.uyarilar) }
        return (nil, nil)
    }

    /// "Benim aracım da bu" (onayla) ya da "Bu ölçüler yanlış" (bildir). Kaydın yeni hâlini döndürür.
    func vote(vehicleId: String, confirm: Bool) async throws -> CommunityVehicleDTO {
        var req = request("vehicles/community/\(vehicleId)/\(confirm ? "onayla" : "sikayet")")
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(["cihaz": Self.deviceId])
        let data: Data
        let resp: URLResponse
        do {
            (data, resp) = try await fetch(req)
        } catch {
            throw ServiceError.unreachable(baseURL.absoluteString + Self.detail(error))
        }
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else {
            if let m = Self.detail(data).0 { throw CommunityShareError.rejected(m) }
            throw ServiceError.server(code)
        }
        guard let r = try? JSONDecoder().decode(CommunityVehicleDTO.self, from: data) else { throw ServiceError.decoding }
        return r
    }

    /// Aracı herkesle paylaşır; topluluktaki kaydı döndürür. Sunucu reddederse CommunityShareError.rejected,
    /// tutarsızlık görürse CommunityShareError.warnings fırlatır (acceptWarnings ile yeniden gönderilir).
    func shareVehicle(_ v: Vehicle, acceptWarnings: Bool = false) async throws -> CommunityVehicleDTO {
        struct Reply: Decodable { let vehicle: CommunityVehicleDTO; let new: Bool }
        var req = request("vehicles/community")
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        var dto = CommunityVehicleDTO(v)
        dto.cihaz = Self.deviceId
        dto.uyarilari_kabul = acceptWarnings
        req.httpBody = try JSONEncoder().encode(dto)
        let data: Data
        let resp: URLResponse
        do {
            (data, resp) = try await fetch(req)
        } catch {
            throw ServiceError.unreachable(baseURL.absoluteString + Self.detail(error))
        }
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else {
            let (msg, warns) = Self.detail(data)
            if code == 409, let w = warns { throw CommunityShareError.warnings(w) }
            if let m = msg { throw CommunityShareError.rejected(m) }
            throw ServiceError.server(code)
        }
        guard let r = try? JSONDecoder().decode(Reply.self, from: data) else { throw ServiceError.decoding }
        return r.vehicle
    }

    /// Eşyaları gönderir, planı döndürür.
    func pack(items: [PackItem], trunk: TrunkShape, timeLimit: Double = 2.0,
              guidance: [String: ItemGuidance] = [:], alternatives: Int = 0,
              previous: PackPlan? = nil) async throws -> PackPlan {
        var req = request("pack")
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(Self.makeRequest(items: items, trunk: trunk, timeLimit: timeLimit,
                                                                 guidance: guidance, alternatives: alternatives,
                                                                 previous: previous))

        let t0 = Date()
        let data: Data
        let resp: URLResponse
        do {
            (data, resp) = try await fetch(req)
        } catch {
            throw ServiceError.unreachable(baseURL.absoluteString + Self.detail(error))
        }
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else { throw ServiceError.server(code) }
        var plan = try Self.decodePlan(data, items: items, trunk: trunk)
        plan.roundTripMs = Date().timeIntervalSince(t0) * 1000
        return plan
    }

    // MARK: - JSON dönüşümleri (test edilebilsin diye ayrı)

    struct RequestDTO: Encodable {
        struct Obstacle: Encodable { let x, y, z, dx, dy, dz: Double }
        struct Trunk: Encodable { let name: String; let W, D, H: Double; let obstacles: [Obstacle] }
        struct Item: Encodable {
            let id, name: String
            let w, d, h, weight: Double
            let fragile, upright: Bool
            var priority: Bool            // "bu bagajda olmalı" ile sonradan true yapılabilir
            let soft: Bool
            let top_load: String          // kırılganın üstüne: none | light | any ("" = kırılgan değil)
            let access: Bool              // kapağa yakın, kolay ulaşılsın
            var zone: [Zone] = []         // kullanıcı yönlendirmesi (9.12)
            var avoid: [[Double]] = []
            var cabin = false
            var deformable = false        // şekil alabilir (11.12)
        }
        /// ["y", alt, üst] olarak kodlanır (sunucu: (eksen, alt, üst))
        struct Zone: Encodable {
            let axis: String; let lo: Double; let hi: Double
            func encode(to encoder: Encoder) throws {
                var c = encoder.unkeyedContainer()
                try c.encode(axis); try c.encode(lo); try c.encode(hi)
            }
        }
        let trunk: Trunk
        var items: [Item]
        let time_limit: Double
        let suggestions: Bool
        var alternatives: Int = 0
        var previous: [String: [Double]] = [:]
    }

    /// Adından kırılgan olduğu belli eşyalar (kullanıcı işaretlemeyi unutsa da) kırılgan sayılır;
    /// üstüne ne konabileceği TopLoad.defaultFor(name:) ile belirlenir (laptop → hafif eşya, vazo → hiçbir şey).
    static let fragileWords = ["laptop", "bilgisayar", "notebook", "tablet", "ipad", "monitör", "monitor", "ekran",
                               "televizyon", "tv", "vazo", "ayna", "cam ", "cam eşya", "camlı", "porselen", "seramik",
                               "tabak", "bardak", "yumurta", "kırılır", "kırılgan", "kamera", "drone", "konsol", "kulaklık"]

    static func looksFragile(_ name: String) -> Bool {
        let n = " " + name.lowercased(with: Locale(identifier: "tr_TR")) + " "
        return fragileWords.contains { n.contains($0) }
    }

    static func makeRequest(items: [PackItem], trunk: TrunkShape, timeLimit: Double,
                            guidance: [String: ItemGuidance] = [:], alternatives: Int = 0,
                            previous: PackPlan? = nil) -> RequestDTO {
        var r = RequestDTO(
            trunk: .init(name: trunk.name, W: trunk.W, D: trunk.D, H: trunk.H,
                         obstacles: trunk.obstacles.map { .init(x: $0.x, y: $0.y, z: $0.z, dx: $0.dx, dy: $0.dy, dz: $0.dz) }),
            items: items.map {
                let fragile = $0.kirilgan || looksFragile($0.name)
                return .init(id: $0.id.uuidString, name: $0.name, w: $0.en, d: $0.boy, h: $0.yukseklik,
                             weight: $0.agirlik, fragile: fragile, upright: $0.dikDurmali,
                             priority: $0.oncelikli, soft: $0.yumusakMi,
                             top_load: fragile ? $0.ustYukEtkin.rawValue : "",
                             access: $0.erisimli)
            },
            time_limit: timeLimit,
            suggestions: true)
        for (k, it) in items.enumerated() where it.sekilAlirEtkin && !(it.kirilgan || looksFragile(it.name)) {
            r.items[k].deformable = true
        }
        for k in r.items.indices {
            guard let g = guidance[r.items[k].id] else { continue }
            r.items[k].zone = g.zone.map { .init(axis: $0.axis, lo: $0.lo, hi: $0.hi) }
            r.items[k].avoid = g.avoid
            r.items[k].cabin = g.cabin
            if g.mustFit { r.items[k].priority = true }   // "bu bagajda olmalı"
        }
        r.alternatives = alternatives
        if let previous {
            for b in previous.boxes {
                if let id = b.itemId { r.previous[id] = [b.x, b.y, b.z, b.dx, b.dy, b.dz, Double(b.step)] }
            }
        }
        return r
    }

    private struct ResponseDTO: Decodable {
        struct Placement: Decodable {
            let step: Int; let itemId: String; let name: String; let x, y, z, dx, dy, dz: Double
            let squeezed: Bool?           // yumuşak eşya sıkıştırılarak konuldu
            let reshaped: Bool?           // şekil alabilen eşya başka biçimde konuldu (11.12)
        }
        struct Unplaced: Decodable { let itemId: String; let name: String }
        struct Removal: Decodable { let removeNames: [String]; let removedVolumeL: Double; let removedCabinPlace: [String?] }
        struct Suggestion: Decodable { let itemName: String; let cabinPlace: String?; let removals: [Removal] }
        let placements: [Placement]
        let unplaced: [Unplaced]
        let volumeUtilization: Double
        let elapsedMs: Double
        let suggestions: [Suggestion]?
        struct Alt: Decodable { let label: String; let placements: [Placement]; let unplaced: [Unplaced]; let volumeUtilization: Double }
        let alternatives: [Alt]?
        let cabin: [Suggestion]?
    }

    static func decodePlan(_ data: Data, items: [PackItem], trunk: TrunkShape) throws -> PackPlan {
        let dec = JSONDecoder()
        dec.keyDecodingStrategy = .convertFromSnakeCase
        guard let r = try? dec.decode(ResponseDTO.self, from: data) else { throw ServiceError.decoding }
        let fragileIds = Set(items.filter { $0.kirilgan || looksFragile($0.name) }.map { $0.id.uuidString })
        var byId: [String: PackItem] = [:]
        for it in items { byId[it.id.uuidString] = it }
        func boxes(_ ps: [ResponseDTO.Placement]) -> [PlannedBox] {
            ps.map { p in
                let it = byId[p.itemId]
                return PlannedBox(step: p.step, name: p.name, x: p.x, y: p.y, z: p.z,
                                  dx: p.dx, dy: p.dy, dz: p.dz, fragile: fragileIds.contains(p.itemId),
                                  topLoad: fragileIds.contains(p.itemId) ? it?.ustYukEtkin.rawValue : nil,
                                  squeezed: p.squeezed,
                                  reshaped: p.reshaped,
                                  upright: it?.dikDurmali, soft: it?.yumusakMi,
                                  heavy: it.map { $0.agirlik >= 15 }, priority: it?.oncelikli,
                                  access: it?.erisimli, itemId: p.itemId)
            }
        }
        let cabin = (r.cabin ?? []).map { PlanSuggestion(itemName: $0.itemName, cabinPlace: $0.cabinPlace, removals: []) }
        let mainSuggestions = (r.suggestions ?? []).map { s in
            PlanSuggestion(itemName: s.itemName, cabinPlace: s.cabinPlace,
                           removals: s.removals.map { .init(removeNames: $0.removeNames,
                                                             removedVolumeL: $0.removedVolumeL,
                                                             removedCabinPlace: $0.removedCabinPlace) })
        }
        let alts = (r.alternatives ?? []).map { a in
            let un = a.unplaced.map(\.name)
            // sığmayanlar için öneri ana plandan (kabindeki yer eşyaya bağlı, plana değil)
            return PackPlan(trunk: trunk, boxes: boxes(a.placements), unplaced: un, volumeUtilization: a.volumeUtilization,
                            unplacedIds: a.unplaced.map(\.itemId),
                            suggestions: mainSuggestions.filter { un.contains($0.itemName) }
                                .map { PlanSuggestion(itemName: $0.itemName, cabinPlace: $0.cabinPlace, removals: []) },
                            computeMs: r.elapsedMs, label: a.label, cabin: cabin)
        }
        return PackPlan(
            trunk: trunk,
            boxes: boxes(r.placements),
            unplaced: r.unplaced.map(\.name),
            volumeUtilization: r.volumeUtilization,
            unplacedIds: r.unplaced.map(\.itemId),
            suggestions: (r.suggestions ?? []).map { s in
                PlanSuggestion(itemName: s.itemName, cabinPlace: s.cabinPlace,
                               removals: s.removals.map { .init(removeNames: $0.removeNames,
                                                                 removedVolumeL: $0.removedVolumeL,
                                                                 removedCabinPlace: $0.removedCabinPlace) })
            },
            computeMs: r.elapsedMs,
            label: alts.isEmpty ? nil : "Önerilen",
            alternatives: alts,
            cabin: cabin)
    }
}
