//
//  VehicleDatabase.swift
//  Arca
//
//  H5: Uygulamaya gömülü araç bagaj veritabanı (vehicles.sqlite, salt okunur).
//  Dosya depodaki data/vehicles.csv'den üretilir:  cd server && python3 -m arca.vehicles build
//
//  Bagaj modeli: W = davlumbazlar arası (en dar) genişlik, D = taban uzunluğu, H = kaynaktaki yükseklik.
//  Davlumbaz konumu kaynaklarda olmadığı için en dar genişlik tüm tabana uygulanır (güvenli taraf).
//

import Foundation
import SQLite3

struct Vehicle: Identifiable, Hashable, Sendable, Codable {
    let id: String
    let marka: String
    let model: String
    let kasa: String
    let yillar: String
    let uzunluk: Double          // cm, taban (koltuk sırtlığı → bagaj ağzı)
    let genislikDar: Double      // cm, davlumbazlar arası / en dar
    let genislikMax: Double?     // cm, en geniş yer (davlumbazların önü/arkası); varsa yan cepler modellenir
    let yukseklik: Double        // cm
    let yukseklikTanimi: String  // raf_alti | bagaj_agzi | yukleme_yuksekligi | hacimden_tahmin
    let hacim: Double?           // litre (VDA), varsa
    let kaynakTuru: String
    let kaynakURL: String
    let notlar: String

    var ad: String { "\(marka) \(model)" }

    /// Yerleştirme algoritmasına giden bagaj şekli
    /// En geniş yer biliniyorsa bagaj o genişlikte çizilir ve iki yana tekerlek davlumbazı ENGELİ konur (9.12):
    /// davlumbazların önündeki ve arkasındaki yan cepler de kullanılabilir. Davlumbazın konumu ve boyu kaynaklarda
    /// yok; TrunkPreset.shape'teki varsayım kullanılır (derinliğin %27'sinden başlar, %47'si kadar, yükseklik
    /// min(25 cm, H/2)). Bilinmiyorsa bagaj en dar yerden ölçülmüş düz kutudur (güvenli taraf).
    var shape: TrunkShape {
        var s: TrunkShape
        if let mx = genislikMax, mx > genislikDar + 2 {
            s = TrunkPreset.shape(name: ad, W: mx, D: uzunluk, H: yukseklik, arch: (mx - genislikDar) / 2)
        } else {
            s = TrunkShape(name: ad, W: genislikDar, D: uzunluk, H: yukseklik)
        }
        s.top = topStyle
        return s
    }

    /// Bagajın üstü: sedanda kapalı (kapak), station'da sarmal örtü, diğerlerinde bagaj rafı. Açık (raf yok,
    /// koltuk sırtı bagajdan alçak) yalnız MPV'de ve kullanıcının "bagaj rafı yok" dediği araçlarda. Kaynaktan gelen
    /// araçlarda yükseklik bazen ağza kadar ölçülmüştür (Duster) ama araçta raf vardır → raflı çizilir.
    var topStyle: String {
        if kasa == "sedan" { return "lid" }
        let userMade = id.hasPrefix("user-") || kaynakTuru == "topluluk"
        if kasa == "mpv" || (userMade && yukseklikTanimi == "bagaj_agzi") { return "open" }
        if kasa == "station" { return "cover" }
        return "shelf"
    }

    var olcuMetni: String {
        String(format: "%.0f × %.0f × %.0f cm", genislikDar, uzunluk, yukseklik)
    }

    var yukseklikAciklama: String {
        switch yukseklikTanimi {
        case "raf_alti": return "yükseklik: bagaj rafı altına kadar"
        case "bagaj_agzi": return "yükseklik: bagaj ağzı açıklığı"
        case "hacimden_tahmin": return "yükseklik: hacimden tahmin - ölçmen önerilir"
        case "yukleme_yuksekligi": return "yükseklik: üreticinin yükleme yüksekliği (raf yokken)"
        default: return "yükseklik: \(yukseklikTanimi)"
        }
    }

    var kaynakAciklama: String {
        switch kaynakTuru {
        case "uretici_kilavuz": return "Kaynak: üretici kullanım kılavuzu"
        case "uretici_teknik_sayfa": return "Kaynak: üretici teknik ölçü sayfası"
        case "uretici_brosur": return "Kaynak: üretici broşürü"
        case "uretici_basin": return "Kaynak: üretici basın bülteni"
        case "ikincil_resmi": return "Kaynak: ikincil site (resmî veri)"
        case "kendi_olcum": return "Kaynak: kendi ölçümümüz"
        case "kullanici": return "Kaynak: senin girdiğin ölçüler"
        case "topluluk": return "Kaynak: topluluk (kullanıcı ölçümü, doğrulanmamış)"
        default: return "Kaynak: \(kaynakTuru)"
        }
    }

    var kasaAdi: String {
        switch kasa {
        case "hatchback": return "Hatchback"
        case "sedan": return "Sedan"
        case "suv": return "SUV"
        case "station": return "Station wagon"
        case "mpv": return "MPV"
        default: return kasa
        }
    }
}

final class VehicleDatabase: Sendable {
    static let shared = VehicleDatabase()

    let vehicles: [Vehicle]
    let loadError: String?

    init(url: URL? = VehicleDatabase.bundledURL()) {
        guard let url else {
            vehicles = []
            loadError = "vehicles.sqlite uygulamada bulunamadı"
            return
        }
        do {
            vehicles = try Self.read(url)
            loadError = nil
        } catch {
            vehicles = []
            loadError = "\(error)"
        }
    }

    static func bundledURL() -> URL? {
        for b in [Bundle.main] + Bundle.allBundles {
            if let u = b.url(forResource: "vehicles", withExtension: "sqlite") { return u }
        }
        return nil
    }

    var brands: [String] { Array(Set(vehicles.map(\.marka))).sorted() }

    func find(_ id: String) -> Vehicle? { vehicles.first { $0.id == id } }

    /// Marka, model ve kasa tipinde arar (büyük/küçük harf ve aksan duyarsız)
    func search(_ text: String) -> [Vehicle] {
        let q = text.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return vehicles }
        return vehicles.filter { v in
            "\(v.ad) \(v.kasaAdi) \(v.yillar)".range(
                of: q, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }

    struct DBError: Error, CustomStringConvertible {
        let description: String
    }

    private static func read(_ url: URL) throws -> [Vehicle] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            sqlite3_close(db)
            throw DBError(description: "Veritabanı açılamadı")
        }
        defer { sqlite3_close(db) }

        let sql = """
            SELECT id, marka, model, kasa, yillar, uzunluk_cm, genislik_dar_cm, genislik_max_cm,
                   yukseklik_cm, yukseklik_tanimi, hacim_l, kaynak_turu, kaynak_url, notlar
            FROM vehicles ORDER BY marka, model
            """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw DBError(description: "Sorgu hazırlanamadı: " + String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }

        func text(_ i: Int32) -> String {
            guard let c = sqlite3_column_text(stmt, i) else { return "" }
            return String(cString: c)
        }
        func optDouble(_ i: Int32) -> Double? {
            sqlite3_column_type(stmt, i) == SQLITE_NULL ? nil : sqlite3_column_double(stmt, i)
        }

        var out: [Vehicle] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            out.append(Vehicle(
                id: text(0), marka: text(1), model: text(2), kasa: text(3), yillar: text(4),
                uzunluk: sqlite3_column_double(stmt, 5), genislikDar: sqlite3_column_double(stmt, 6),
                genislikMax: optDouble(7), yukseklik: sqlite3_column_double(stmt, 8),
                yukseklikTanimi: text(9), hacim: optDouble(10), kaynakTuru: text(11),
                kaynakURL: text(12), notlar: text(13)))
        }
        return out
    }
}
