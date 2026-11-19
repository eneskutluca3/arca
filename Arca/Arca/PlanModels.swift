//
//  PlanModels.swift
//  Arca
//
//  Yerleştirme planının uygulamadaki karşılığı (servisin /pack yanıtı).
//  Koordinatlar cm: x = genişlik, y = derinlik (0 = arka koltuk), z = yükseklik.
//

import Foundation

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
    var suggestions: [PlanSuggestion] = []
    var computeMs: Double? = nil      // servisin hesaplama süresi (H2)
    var roundTripMs: Double? = nil    // telefondan bakıldığında toplam süre (ağ dahil)
}

extension PackPlan {
    /// Gerçek algoritma çıktısı (19.11.2026, kurallar 1–7, doğallık: yatıklık + ağır alçakta + sağlamlık):
    /// 8 örnek eşya, veritabanındaki Dacia Duster bagajında — servis bağlanmadan demo için.
    static let demo = PackPlan(
        trunk: TrunkShape(name: "Dacia Duster (3. nesil)", W: 100, D: 66.5, H: 70.6),
        boxes: [
            PlannedBox(step: 1, name: "Sırt çantası", x: 0, y: 0, z: 0, dx: 30, dy: 20, dz: 45),
            PlannedBox(step: 2, name: "Büyük bavul", x: 30, y: 0, z: 0, dx: 70, dy: 45, dz: 28),
            PlannedBox(step: 3, name: "Su kasası", x: 0, y: 20, z: 0, dx: 27, dy: 40, dz: 30),
            PlannedBox(step: 4, name: "Orta bavul", x: 30, y: 0, z: 28, dx: 40, dy: 60, dz: 25),
            PlannedBox(step: 5, name: "Market kolisi", x: 70, y: 0, z: 28, dx: 30, dy: 40, dz: 30),
            PlannedBox(step: 6, name: "Laptop çantası", x: 30, y: 0, z: 53, dx: 30, dy: 42, dz: 8, fragile: true),
            PlannedBox(step: 7, name: "Ayakkabı kutusu", x: 30, y: 45, z: 0, dx: 35, dy: 13, dz: 22),
            PlannedBox(step: 8, name: "Cam vazo kutusu", x: 0, y: 20, z: 30, dx: 30, dy: 30, dz: 30, fragile: true),
        ],
        unplaced: [],
        volumeUtilization: 0.619
    )
}
