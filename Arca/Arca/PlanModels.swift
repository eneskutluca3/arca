//
//  PlanModels.swift
//  Arca
//
//  Yerleştirme planının uygulamadaki karşılığı (servisin /pack yanıtı).
//  Koordinatlar cm: x = genişlik, y = derinlik (0 = arka koltuk), z = yükseklik.
//

import Foundation
import UIKit

struct PlannedBox: Identifiable, Codable, Equatable {
    var id: Int { step }
    var step: Int
    var name: String
    var x: Double
    var y: Double
    var z: Double
    var dx: Double
    var dy: Double
    var dz: Double
    var fragile: Bool? = nil
    var topLoad: String? = nil    // kırılganın üstüne: none | light | any
    var squeezed: Bool? = nil     // yumuşak eşya en fazla %20 sıkıştırılarak konuldu
    var reshaped: Bool? = nil     // şekil alabilen eşya boşluğa uydurularak (hacim aynı) konuldu
    var upright: Bool? = nil      // dik durmalı
    var soft: Bool? = nil         // yumuşak (çanta, poşet…)
    var heavy: Bool? = nil        // ağır (≥ 15 kg)
    var priority: Bool? = nil     // öncelikli (yolda ilk lazım olacak)
    var access: Bool? = nil       // kapağa yakın: önü ve üstü boş
    var itemId: String? = nil     // eşyanın kimliği (kullanıcı yönlendirmesi için)
}

/// Eşyanın üzerindeki işaretler (3B'de rozet, alt panelde etiket). Kolilerdeki uluslararası işaretlere benzer.
enum ItemMark: Hashable, CaseIterable {
    case fragile, fragileLight, fragileCareful, upright, soft, heavy, squeezed, priority, access, shapeable

    /// Kırılgan eşyanın işareti, üstüne ne konabileceğine göre
    static func fragileMark(_ t: TopLoad) -> ItemMark {
        switch t {
        case .nothing: .fragile
        case .light: .fragileLight
        case .anything: .fragileCareful
        }
    }

    var symbol: String {
        switch self {
        case .fragile: "wineglass.fill"
        case .fragileLight: "wineglass"
        case .fragileCareful: "hand.raised.fill"
        case .upright: "arrow.up"
        case .soft: "cloud.fill"
        case .heavy: "scalemass.fill"
        case .squeezed: "arrow.down.to.line"
        case .shapeable: "hand.draw.fill"
        case .priority: "star.fill"
        case .access: "hand.point.up.left.fill"
        }
    }

    /// Rozet rengi (r, g, b)
    var rgb: (Double, Double, Double) {
        // 16.12: dikkat isteyenler (kırılgan, ağır) temanın uyarı rengi; diğerleri temanın sakin "şekil alan" rengi
        // (Arca'da önceki turuncu ve gri-mavi aynen)
        let c: UIColor
        switch self {
        case .fragile, .fragileLight, .fragileCareful, .heavy: c = Brand.warningUI
        case .upright, .soft, .squeezed, .shapeable, .priority, .access: c = Brand.kitSoftUI
        }
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        c.getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Double(r), Double(g), Double(b))
    }

    var short: String {
        switch self {
        case .fragile: "Kırılgan"
        case .fragileLight: "Kırılgan·hafif"
        case .fragileCareful: "Dikkatli"
        case .upright: "Dik"
        case .soft: "Yumuşak"
        case .heavy: "Ağır"
        case .squeezed: "Bastır"
        case .shapeable: "Şekil"
        case .priority: "Öncelikli"
        case .access: "Kapakta"
        }
    }

    var label: String {
        switch self {
        case .fragile: "Kırılgan · üstüne yük yok"
        case .fragileLight: "Kırılgan · üstüne yalnız hafif"
        case .fragileCareful: "Kırılgan · dikkatli taşı"
        case .upright: "Dik durmalı"
        case .soft: "Yumuşak"
        case .heavy: "Ağır · altta"
        case .squeezed: "Bastırarak koyun"
        case .shapeable: "Şekil vererek koyun"
        case .priority: "Öncelikli"
        case .access: "Kapağa yakın"
        }
    }
}

extension PlannedBox {
    var marks: [ItemMark] {
        var m: [ItemMark] = []
        if fragile == true { m.append(.fragileMark(TopLoad(rawValue: topLoad ?? "") ?? .nothing)) }
        if upright == true { m.append(.upright) }
        if heavy == true { m.append(.heavy) }
        if reshaped == true { m.append(.shapeable) }
        else if squeezed == true { m.append(.squeezed) } else if soft == true { m.append(.soft) }
        if priority == true { m.append(.priority) }
        if access == true { m.append(.access) }
        return m
    }
}

struct TrunkShape: Codable, Equatable {
    struct Obstacle: Codable, Equatable {
        var x: Double, y: Double, z: Double, dx: Double, dy: Double, dz: Double
    }
    var name: String
    var W: Double
    var D: Double
    var H: Double
    var obstacles: [Obstacle] = []
    /// Bagajın üstü nasıl kapanıyor (3B görünüm için): lid (sedan, kapalı bagaj) | shelf (bagaj rafı) |
    /// cover (station: sarmal örtü) | open (raf yok, yükseklik ağza kadar). nil → shelf.
    var top: String? = nil
}

/// Sığmayan eşya için öneri (H6)
struct PlanSuggestion: Codable, Equatable, Identifiable {
    struct Removal: Codable, Equatable, Hashable {
        var removeNames: [String]
        var removedVolumeL: Double
        var removedCabinPlace: [String?]
    }
    var id: String { itemName }
    var itemName: String
    var cabinPlace: String?          // hafifse kabinde önerilen yer
    var removals: [Removal]          // bagaja almak için çıkarılabilecekler
}

struct PackPlan: Codable, Equatable {
    var trunk: TrunkShape
    var boxes: [PlannedBox]
    var unplaced: [String]
    var volumeUtilization: Double
    var unplacedIds: [String] = []    // sığmayanların kimlikleri (unplaced ile aynı sırada)
    var suggestions: [PlanSuggestion] = []
    var computeMs: Double? = nil      // servisin hesaplama süresi (H2)
    var roundTripMs: Double? = nil    // telefondan bakıldığında toplam süre (ağ dahil)
    var label: String? = nil          // "Önerilen", "Daha dengeli", "Daha az üst üste"… (9.12)
    var alternatives: [PackPlan] = [] // aynı derecede iyi ama farklı planlar (9.12)
    var cabin: [PlanSuggestion] = []  // kullanıcının "kabine alacağım" dediği eşyalar
}

/// Kullanıcının plandan sonra bir eşya için verdiği yönlendirme (9.12, "bunun yeri burası olmasın").
/// Sunucuda Item.zone / Item.avoid / cabin olarak uygulanır.
struct ItemGuidance: Equatable {
    struct Zone: Equatable { var axis: String; var lo: Double; var hi: Double }   // x/y: merkez, z: taban (cm)
    var zone: [Zone] = []
    var avoid: [[Double]] = []        // [x, y, z, dx, dy, dz]
    var cabin = false
    var mustFit = false               // "bu bagajda olmalı": öncelikli yapılır (11.12)
    var notes: [String] = []          // kullanıcıya gösterilen açıklamalar ("daha öne")
}

extension PackPlan {
    /// Gerçek algoritma çıktısı (30.11.2026, 4 yöntemli portföy, kurallar 1–7 + yumuşak eşya sıkıştırma):
    /// 10 örnek eşya (eşya hacmi bagajın %86'sı), Dacia Duster bagajı — servis bağlanmadan demo için.
    /// Spor çantası 30 → 24 cm bastırılarak orta bavulun üstüne giriyor.
    static let demo = PackPlan(
        trunk: TrunkShape(name: "Dacia Duster (3. nesil)", W: 100, D: 66.5, H: 70.6),
        boxes: [
            PlannedBox(step: 1, name: "Büyük bavul", x: 0, y: 0, z: 0, dx: 75, dy: 30, dz: 50),
            PlannedBox(step: 2, name: "Orta bavul", x: 0, y: 30, z: 0, dx: 65, dy: 26, dz: 45),
            PlannedBox(step: 3, name: "Cam eşya kolisi", x: 0, y: 0, z: 50, dx: 30, dy: 30, dz: 20, fragile: true),
            PlannedBox(step: 4, name: "Market poşeti", x: 75, y: 0, z: 0, dx: 25, dy: 30, dz: 40),
            PlannedBox(step: 5, name: "Market kolisi", x: 65, y: 30, z: 0, dx: 30, dy: 30, dz: 40),
            PlannedBox(step: 6, name: "Market poşeti", x: 75, y: 0, z: 40, dx: 25, dy: 40, dz: 30),
            PlannedBox(step: 7, name: "Sırt çantası", x: 30, y: 0, z: 50, dx: 45, dy: 30, dz: 20),
            PlannedBox(step: 8, name: "Spor çantası", x: 0, y: 30, z: 45, dx: 60, dy: 30, dz: 24, squeezed: true),
            PlannedBox(step: 9, name: "Laptop çantası", x: 0, y: 56, z: 0, dx: 42, dy: 8, dz: 30, fragile: true),
            PlannedBox(step: 10, name: "Ayakkabı kutusu", x: 65, y: 40, z: 40, dx: 35, dy: 22, dz: 13),
        ],
        unplaced: [],
        volumeUtilization: 0.837
    )
}
