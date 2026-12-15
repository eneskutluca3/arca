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

/// Kırılgan eşyanın üstüne ne konabilir? Kırılganlık tek tip değil: cam vazonun üstü tamamen boş kalmalı,
/// kılıfındaki laptopun üstüne ise bir mont konabilir (3.12). Sunucudaki karşılığı: none / light / any.
enum TopLoad: String, Codable, CaseIterable, Identifiable {
    case nothing = "none"      // hiçbir şey
    case light = "light"       // yalnız hafif eşya (≤ 3 kg; ağırlığı girilmemişse yumuşak ya da küçük)
    case anything = "any"      // her şey (yalnız dikkatli taşınır)

    var id: String { rawValue }

    var title: String {
        switch self {
        case .nothing: "Hiçbir şey"
        case .light: "Hafif eşya"
        case .anything: "Her şey"
        }
    }

    var explanation: String {
        switch self {
        case .nothing: "Üstü tamamen boş kalır. Cam, vazo, tabak, kek gibi eşyalar için."
        case .light: "Üstüne yalnız 3 kg'a kadar ya da yumuşak eşya (mont, poşet, sırt çantası) konur. Kılıfındaki laptop, kamera gibi."
        case .anything: "Yalnız dikkatli taşınır; üstüne her şey konabilir."
        }
    }

    /// Adına göre varsayılan: elektronik cihazlar (kılıfında taşınır) → hafif eşya, diğer kırılganlar → hiçbir şey
    static let lightWords = ["laptop", "bilgisayar", "notebook", "tablet", "ipad", "kamera", "drone", "konsol", "kulaklık"]

    static func defaultFor(name: String) -> TopLoad {
        let n = name.lowercased(with: Locale(identifier: "tr_TR"))
        return lightWords.contains { n.contains($0) } ? .light : .nothing
    }
}

/// Kullanıcının bagaja koyacağı eşya (dikdörtgen prizma kabul edilir).
struct PackItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String = ""
    var en: Double = 0          // cm
    var boy: Double = 0         // cm
    var yukseklik: Double = 0   // cm
    var agirlik: Double = 0     // kg
    var kirilgan = false        // kırılgan
    var ustYuk: TopLoad?        // kırılganın üstüne ne konabilir (nil → adına göre varsayılan)
    var dikDurmali = false      // yatırılamaz
    var oncelik: Bool?          // "mutlaka bagaja" (eski kayıtlarda yok → nil = hayır)
    var yumusak: Bool?          // çanta vb.: üstüne kutu/bavul konmaz (eski kayıtlarda yok → nil = hayır)
    var erisim: Bool?           // kapağa yakın, kolay ulaşılsın: önü ve üstü boş kalır (nil = hayır)
    var sekilAlir: Bool?        // şekil alabilir (poşet, yorgan…); nil → adına göre (11.12)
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

    /// Etkin "üstüne konabilir" seçimi (kullanıcı seçmediyse adına göre)
    var ustYukEtkin: TopLoad {
        get { ustYuk ?? TopLoad.defaultFor(name: name) }
        set { ustYuk = newValue }
    }

    /// Şekil alabilir mi? Kullanıcı seçmediyse adına göre: poşet, torba, yorgan, mont, battaniye, kıyafet…
    var sekilAlirEtkin: Bool {
        get { sekilAlir ?? PackItem.looksDeformable(name) }
        set { sekilAlir = newValue }
    }

    static let deformableWords = ["poşet", "torba", "yorgan", "mont", "battaniye", "uyku tulumu", "kıyafet",
                                  "çamaşır", "yastık", "havlu", "nevresim", "kaban", "file"]

    static func looksDeformable(_ name: String) -> Bool {
        let n = " " + name.lowercased(with: Locale(identifier: "tr_TR")) + " "
        return deformableWords.contains { n.contains($0) }
    }

    var erisimli: Bool {
        get { erisim ?? false }
        set { erisim = newValue }
    }

    var yumusakMi: Bool {
        get { yumusak ?? false }
        set { yumusak = newValue }
    }

    /// Hacim (litre): cm³ / 1000
    var hacimLitre: Double { en * boy * yukseklik / 1000 }

    /// Aynı eşya mı? (16.12: listede "×2" diye tek satırda gösterilir) — ad, ölçüler (±0,5 cm), ağırlık ve
    /// tüm işaretler aynıysa aynı eşyadır. Kimlik ve eklenme zamanı sayılmaz.
    var groupKey: String {
        func r(_ v: Double) -> Int { Int((v * 2).rounded()) }
        return [name.lowercased(with: Locale(identifier: "tr_TR")), "\(r(en))", "\(r(boy))", "\(r(yukseklik))",
                "\(Int((agirlik * 10).rounded()))", "\(kirilgan)", "\(ustYuk.map { "\($0)" } ?? "-")", "\(dikDurmali)",
                "\(oncelikli)", "\(yumusak ?? false)", "\(erisim ?? false)", "\(sekilAlir.map { "\($0)" } ?? "-")"]
            .joined(separator: "|")
    }
}

/// Eşya listesini tutar ve telefonda JSON dosyası olarak saklar.
/// (Araç veritabanı ayrıca SQLite'ta tutulacak.)
@Observable
final class ItemStore {
    private(set) var items: [PackItem] = []
    @ObservationIgnored private let url: URL

    /// `seed`: dosya hiç yoksa (ilk açılış) başlangıç içeriği — kayıtlı eşyalar kütüphanesi için kullanılır.
    init(filename: String = "items.json", seed: [PackItem] = []) {
        url = URL.documentsDirectory.appending(path: filename)
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([PackItem].self, from: data) {
            items = decoded
        } else if !seed.isEmpty {
            items = seed.map { var it = $0; it.id = UUID(); return it }
            save()
        }
    }

    /// Kayıtlı eşyalar kütüphanesi (library.json): kullanıcının ölçüp eklediği her eşya burada da saklanır;
    /// listeden silinse bile kalır, sonra "Kayıtlı eşyalarım"dan seçilip tekrar eklenir (14.12).
    /// İlk açılışta H1'de ölçülen 11 eşyayla başlar.
    static func library() -> ItemStore { ItemStore(filename: "library.json", seed: deneyItems) }

    /// Aynı ad ve ölçülerde (±0,5 cm) bir eşya yoksa kütüphaneye ekler.
    func remember(_ item: PackItem) {
        let same = items.contains {
            $0.name.lowercased() == item.name.lowercased()
                && abs($0.en - item.en) < 0.5 && abs($0.boy - item.boy) < 0.5 && abs($0.yukseklik - item.yukseklik) < 0.5
        }
        guard !same, !item.name.isEmpty else { return }
        var it = item
        it.id = UUID()
        items.append(it)
        save()
    }

    func remove(id: UUID) { items.removeAll { $0.id == id }; save() }

    var totalLitre: Double { items.reduce(0) { $0 + $1.hacimLitre } }
    var totalKg: Double { items.reduce(0) { $0 + $1.agirlik } }

    func add(_ item: PackItem) { items.append(item); save() }

    func update(_ item: PackItem) {
        guard let i = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[i] = item
        save()
    }

    func delete(at offsets: IndexSet) { items.remove(atOffsets: offsets); save() }

    /// Aynı eşyalar bir arada (ilk eklenme sırasıyla) — listede tek satır, "×n"
    var groups: [[PackItem]] {
        var order: [String] = [], byKey: [String: [PackItem]] = [:]
        for it in items {
            let k = it.groupKey
            if byKey[k] == nil { order.append(k) }
            byKey[k, default: []].append(it)
        }
        return order.compactMap { byKey[$0] }
    }

    /// Aynı eşyadan bir tane daha ekler
    func duplicate(_ item: PackItem) {
        var it = item
        it.id = UUID()
        it.createdAt = Date()
        items.append(it)
        save()
    }

    /// Gruptan bir tane çıkarır (en son ekleneni)
    func removeOne(of group: [PackItem]) {
        guard let last = group.last, let i = items.lastIndex(where: { $0.id == last.id }) else { return }
        items.remove(at: i)
        save()
    }

    /// Gruptaki tüm eşyaları siler
    func removeGroup(_ group: [PackItem]) {
        let ids = Set(group.map(\.id))
        items.removeAll { ids.contains($0.id) }
        save()
    }

    /// Gruptaki tüm eşyaları düzenlenmiş hâle getirir (kimlikleri ve eklenme zamanları korunur)
    func updateGroup(_ ids: [UUID], with edited: PackItem) {
        for (i, it) in items.enumerated() where ids.contains(it.id) {
            var n = edited
            n.id = it.id
            n.createdAt = it.createdAt
            items[i] = n
        }
        save()
    }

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

    /// Seçilen hazır eşyaları (örnek / ölçtüğüm) yeni kimlikle listeye ekler; aynı eşya birden çok kez eklenebilir.
    func addCopies(_ list: [PackItem]) {
        for var it in list {
            it.id = UUID()
            it.createdAt = Date()
            items.append(it)
        }
        save()
    }

    func addDemoItems() { addCopies(Self.demoItems) }

    /// Enes'in H1'de kamerayla ölçtüğü 11 eşya (14.12; experiments/H1). Ölçüler 3 kamera ölçümünün ortalaması
    /// (kenarlar büyükten küçüğe), ağırlıklar TAHMİNİ (tartılmadı; bavullar dolu varsayıldı). H4 deneyinde kullanılır.
    static let deneyItems: [PackItem] = [
        PackItem(name: "Büyük bavul", en: 74.7, boy: 49.9, yukseklik: 30.9, agirlik: 18, source: .ar),
        PackItem(name: "Orta bavul", en: 65.2, boy: 43.7, yukseklik: 27.7, agirlik: 12, source: .ar),
        PackItem(name: "Kabin bavulu", en: 54.9, boy: 34.3, yukseklik: 23.4, agirlik: 7, source: .ar),
        PackItem(name: "Büyük koli", en: 82.8, boy: 70.1, yukseklik: 37.1, agirlik: 5, source: .ar),
        PackItem(name: "Koli", en: 42.0, boy: 40.5, yukseklik: 17.3, agirlik: 4, source: .ar),
        PackItem(name: "Yassı kutu", en: 52.9, boy: 22.5, yukseklik: 5.4, agirlik: 1, source: .ar),
        PackItem(name: "Yassı kutu 2", en: 50.0, boy: 30.0, yukseklik: 6.6, agirlik: 1, source: .ar),
        PackItem(name: "Sırt çantası", en: 39.5, boy: 30.6, yukseklik: 9.9, agirlik: 3, yumusak: true, source: .ar),
        PackItem(name: "Küçük kutu", en: 34.7, boy: 19.4, yukseklik: 11.5, agirlik: 1, source: .ar),
        PackItem(name: "Ayakkabı kutusu", en: 32.4, boy: 22.2, yukseklik: 12.2, agirlik: 1, source: .ar),
        PackItem(name: "Kargo kutusu", en: 28.3, boy: 20.7, yukseklik: 10.9, agirlik: 1, source: .ar),
    ]

    func addDeneyItems() { addCopies(Self.deneyItems) }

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
