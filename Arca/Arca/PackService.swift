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

struct PackService {
    let baseURL: URL

    init?(address: String) {
        guard let url = PackService.url(from: address) else { return nil }
        baseURL = url
    }

    static func url(from address: String) -> URL? {
        var s = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else { return nil }
        if !s.lowercased().hasPrefix("http") { s = "http://" + s }
        while s.hasSuffix("/") { s.removeLast() }
        guard let url = URL(string: s), url.host != nil else { return nil }
        return url
    }

    private func request(_ path: String) -> URLRequest {
        var r = URLRequest(url: baseURL.appending(path: path))
        r.timeoutInterval = 15
        return r
    }

    /// Servis ayakta mı?
    func health() async throws -> Bool {
        do {
            let (data, resp) = try await URLSession.shared.data(for: request("health"))
            guard (resp as? HTTPURLResponse)?.statusCode == 200 else { return false }
            return String(decoding: data, as: UTF8.self).contains("ok")
        } catch {
            throw ServiceError.unreachable(baseURL.absoluteString)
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
        var yukseklik: Double
        var yukseklik_tanimi: String
        var hacim: Double?
        var olcum: String?
        var eklenme: String?

        var vehicle: Vehicle {
            Vehicle(id: id ?? "community-?", marka: marka, model: model, kasa: kasa, yillar: yillar,
                    uzunluk: uzunluk, genislikDar: genislik_dar, genislikMax: nil, yukseklik: yukseklik,
                    yukseklikTanimi: yukseklik_tanimi, hacim: hacim, kaynakTuru: "topluluk", kaynakURL: "",
                    notlar: olcum == "kamera" ? "Topluluk: kamerayla ölçülmüş" : "Topluluk: elle girilmiş")
        }

        init(_ v: Vehicle) {
            marka = v.marka; model = v.model; kasa = v.kasa; yillar = v.yillar
            uzunluk = v.uzunluk; genislik_dar = v.genislikDar; yukseklik = v.yukseklik
            yukseklik_tanimi = v.yukseklikTanimi; hacim = v.hacim
            olcum = v.kaynakTuru == "kendi_olcum" ? "kamera" : "elle"
        }
    }

    /// Herkesin paylaştığı araçlar
    func communityVehicles() async throws -> [Vehicle] {
        let data: Data
        let resp: URLResponse
        do {
            (data, resp) = try await URLSession.shared.data(for: request("vehicles/community"))
        } catch {
            throw ServiceError.unreachable(baseURL.absoluteString)
        }
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            throw ServiceError.server((resp as? HTTPURLResponse)?.statusCode ?? 0)
        }
        guard let rows = try? JSONDecoder().decode([CommunityVehicleDTO].self, from: data) else { throw ServiceError.decoding }
        return rows.map(\.vehicle)
    }

    /// Aracı herkesle paylaşır; topluluktaki kaydı döndürür
    func shareVehicle(_ v: Vehicle) async throws -> Vehicle {
        struct Reply: Decodable { let vehicle: CommunityVehicleDTO; let new: Bool }
        var req = request("vehicles/community")
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(CommunityVehicleDTO(v))
        let data: Data
        let resp: URLResponse
        do {
            (data, resp) = try await URLSession.shared.data(for: req)
        } catch {
            throw ServiceError.unreachable(baseURL.absoluteString)
        }
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else { throw ServiceError.server(code) }
        guard let r = try? JSONDecoder().decode(Reply.self, from: data) else { throw ServiceError.decoding }
        return r.vehicle.vehicle
    }

    /// Eşyaları gönderir, planı döndürür.
    func pack(items: [PackItem], trunk: TrunkShape, timeLimit: Double = 2.0) async throws -> PackPlan {
        var req = request("pack")
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(Self.makeRequest(items: items, trunk: trunk, timeLimit: timeLimit))

        let t0 = Date()
        let data: Data
        let resp: URLResponse
        do {
            (data, resp) = try await URLSession.shared.data(for: req)
        } catch {
            throw ServiceError.unreachable(baseURL.absoluteString)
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
            let fragile, upright, priority, soft: Bool
            let top_load: String          // kırılganın üstüne: none | light | any ("" = kırılgan değil)
            let access: Bool              // kapağa yakın, kolay ulaşılsın
        }
        let trunk: Trunk
        let items: [Item]
        let time_limit: Double
        let suggestions: Bool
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

    static func makeRequest(items: [PackItem], trunk: TrunkShape, timeLimit: Double) -> RequestDTO {
        RequestDTO(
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
    }

    private struct ResponseDTO: Decodable {
        struct Placement: Decodable {
            let step: Int; let itemId: String; let name: String; let x, y, z, dx, dy, dz: Double
            let squeezed: Bool?           // yumuşak eşya sıkıştırılarak konuldu
        }
        struct Unplaced: Decodable { let itemId: String; let name: String }
        struct Removal: Decodable { let removeNames: [String]; let removedVolumeL: Double; let removedCabinPlace: [String?] }
        struct Suggestion: Decodable { let itemName: String; let cabinPlace: String?; let removals: [Removal] }
        let placements: [Placement]
        let unplaced: [Unplaced]
        let volumeUtilization: Double
        let elapsedMs: Double
        let suggestions: [Suggestion]?
    }

    static func decodePlan(_ data: Data, items: [PackItem], trunk: TrunkShape) throws -> PackPlan {
        let dec = JSONDecoder()
        dec.keyDecodingStrategy = .convertFromSnakeCase
        guard let r = try? dec.decode(ResponseDTO.self, from: data) else { throw ServiceError.decoding }
        let fragileIds = Set(items.filter { $0.kirilgan || looksFragile($0.name) }.map { $0.id.uuidString })
        var byId: [String: PackItem] = [:]
        for it in items { byId[it.id.uuidString] = it }
        return PackPlan(
            trunk: trunk,
            boxes: r.placements.map { p in
                let it = byId[p.itemId]
                return PlannedBox(step: p.step, name: p.name, x: p.x, y: p.y, z: p.z,
                                  dx: p.dx, dy: p.dy, dz: p.dz, fragile: fragileIds.contains(p.itemId),
                                  topLoad: fragileIds.contains(p.itemId) ? it?.ustYukEtkin.rawValue : nil,
                                  squeezed: p.squeezed,
                                  upright: it?.dikDurmali, soft: it?.yumusakMi,
                                  heavy: it.map { $0.agirlik >= 15 }, priority: it?.oncelikli,
                                  access: it?.erisimli)
            },
            unplaced: r.unplaced.map(\.name),
            volumeUtilization: r.volumeUtilization,
            suggestions: (r.suggestions ?? []).map { s in
                PlanSuggestion(itemName: s.itemName, cabinPlace: s.cabinPlace,
                               removals: s.removals.map { .init(removeNames: $0.removeNames,
                                                                 removedVolumeL: $0.removedVolumeL,
                                                                 removedCabinPlace: $0.removedCabinPlace) })
            },
            computeMs: r.elapsedMs)
    }
}
