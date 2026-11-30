//
//  Models.swift
//  Arca
//
//  Eşya modeli ve eşya listesinin saklanması.
//

import Foundation
import Observation
import SwiftUI

enum MeasureSource: String, Codable {
    case ar      // kamerayla (ARKit) ölçüldü
    case manual  // elle girildi (yedek yöntem)
    case a4      // A4 kâğıdı referanslı fotoğrafla ölçüldü (homografi)

    var isMeasured: Bool { self != .manual }
}

/// Kullanıcının bagaja koyacağı eşya (dikdörtgen prizma kabul edilir).
struct PackItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String = ""
    var en: Double = 0          // cm
    var boy: Double = 0         // cm
    var yukseklik: Double = 0   // cm
    var agirlik: Double = 0     // kg
    var kirilgan = false        // üste konmalı
    var dikDurmali = false      // yatırılamaz
    var oncelik: Bool?          // "mutlaka bagaja" (eski kayıtlarda yok → nil = hayır)
    var yumusak: Bool?          // çanta vb.: üstüne kutu/bavul konmaz (eski kayıtlarda yok → nil = hayır)
    var source: MeasureSource = .manual
    var createdAt = Date()

    // H1 deneyi için şerit metre ölçüleri (isteğe bağlı)
    var gercekEn: Double?
    var gercekBoy: Double?
    var gercekYukseklik: Double?

    var oncelikli: Bool {
        get { oncelik ?? false }
        set { oncelik = newValue }
    }

    var yumusakMi: Bool {
        get { yumusak ?? false }
        set { yumusak = newValue }
    }

    /// Hacim (litre): cm³ / 1000
    var hacimLitre: Double { en * boy * yukseklik / 1000 }
}

/// Eşya listesini tutar ve telefonda JSON dosyası olarak saklar.
/// (Araç veritabanı ayrıca SQLite'ta tutulacak.)
@Observable
final class ItemStore {
    private(set) var items: [PackItem] = []
    @ObservationIgnored private let url: URL

    init(filename: String = "items.json") {
        url = URL.documentsDirectory.appending(path: filename)
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([PackItem].self, from: data) {
            items = decoded
        }
    }

    var totalLitre: Double { items.reduce(0) { $0 + $1.hacimLitre } }

    func add(_ item: PackItem) { items.append(item); save() }

    func update(_ item: PackItem) {
        guard let i = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[i] = item
        save()
    }

    func delete(at offsets: IndexSet) { items.remove(atOffsets: offsets); save() }

    func removeAll() { items.removeAll(); save() }

    /// Örnek eşyalar: ÇOK DOLU bir aile yükü — Dacia Duster bagajının (≈ 470 L) %86'sı (10 eşya, ≈ 403 L).
    /// Kurallara uyarak hepsinin sığdığı kesin çözücüyle (CP-SAT) doğrulandı; uygulama 2 s'de bulur.
    /// Elle dizmesi zor: kırılganlar üste ya da sert zemine, ağırlar alta, çantalar ezilmeden, spor çantası
    /// biraz bastırılarak. (experiments/zor/ ve 30.11 YZ günlüğü)
    static let demoItems: [PackItem] = [
        PackItem(name: "Büyük bavul", en: 75, boy: 50, yukseklik: 30, agirlik: 20),
        PackItem(name: "Orta bavul", en: 65, boy: 45, yukseklik: 26, agirlik: 14),
        PackItem(name: "Spor çantası", en: 60, boy: 30, yukseklik: 30, agirlik: 7, yumusak: true),
        PackItem(name: "Sırt çantası", en: 45, boy: 30, yukseklik: 20, agirlik: 5, yumusak: true),
        PackItem(name: "Cam eşya kolisi", en: 30, boy: 20, yukseklik: 30, agirlik: 6, kirilgan: true),
        PackItem(name: "Laptop çantası", en: 42, boy: 30, yukseklik: 8, agirlik: 3, kirilgan: true, yumusak: true),
        PackItem(name: "Ayakkabı kutusu", en: 35, boy: 22, yukseklik: 13, agirlik: 1),
        PackItem(name: "Market kolisi", en: 40, boy: 30, yukseklik: 30, agirlik: 8),
        PackItem(name: "Market poşeti", en: 40, boy: 25, yukseklik: 30, agirlik: 3, yumusak: true),
        PackItem(name: "Market poşeti", en: 40, boy: 25, yukseklik: 30, agirlik: 3, yumusak: true),
    ]

    func addDemoItems() {
        for var it in Self.demoItems {
            it.id = UUID()
            it.createdAt = Date()
            items.append(it)
        }
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            try? data.write(to: url, options: .atomic)
        }
    }

    // MARK: - H1 deneyi dışa aktarımı

    /// Kamerayla (AR ya da A4 fotoğraf) ölçülen eşyaları experiments/H1/h1_olcumler.csv biçiminde verir.
    /// A4 ile ölçülenlerin "not" sütununa a4_fotograf yazılır (iki yöntem karşılaştırılabilsin).
    /// Aynı adla birden çok ölçüm yapılırsa olcum_no 1, 2, 3… olarak artar.
    func h1CSV() -> String {
        var rows = ["esya_id,esya_adi,boyut,gercek_cm,olcum_no,olcum_cm,isik,yuzey,tarih,not"]
        let df = ISO8601DateFormatter()
        df.formatOptions = [.withFullDate]
        var counter: [String: Int] = [:]
        for it in items where it.source.isMeasured {
            counter[it.name, default: 0] += 1
            let no = counter[it.name]!
            let dims: [(String, Double?, Double)] = [("en", it.gercekEn, it.en),
                                                     ("boy", it.gercekBoy, it.boy),
                                                     ("yukseklik", it.gercekYukseklik, it.yukseklik)]
            for (boyut, gercek, olcum) in dims {
                let g = gercek.map { String(format: "%.1f", $0) } ?? ""
                let name = Self.csvEscape(it.name)
                let not = it.source == .a4 ? "a4_fotograf" : ""
                rows.append("\(name),\(name),\(boyut),\(g),\(no),\(String(format: "%.1f", olcum)),,,\(df.string(from: it.createdAt)),\(not)")
            }
        }
        return rows.joined(separator: "\n") + "\n"
    }

    /// CSV'yi geçici bir dosyaya yazar (paylaşma menüsü için).
    func h1ExportURL() -> URL {
        let out = URL.temporaryDirectory.appending(path: "arca_h1_olcumler.csv")
        try? h1CSV().write(to: out, atomically: true, encoding: .utf8)
        return out
    }

    static func csvEscape(_ s: String) -> String {
        if s.contains(",") || s.contains("\"") || s.contains("\n") {
            return "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return s
    }
}
