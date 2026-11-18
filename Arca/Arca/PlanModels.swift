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
    /// Gerçek algoritma çıktısı (uç nokta + tavlama + doğallık, tüm kısıtlar açık, 14.11.2026).
    /// Bagaj: gerçekçi kompakt hatchback ölçüleri (yaklaşık; davlumbazlar her yanda 5 cm). — servis bağlanana kadar demo için.
    static let demo = PackPlan(
        trunk: TrunkShape(name: "Örnek kompakt hatchback", W: 100, D: 75, H: 52,
                          obstacles: [.init(x: 0, y: 20, z: 0, dx: 5, dy: 35, dz: 25),
                                      .init(x: 95, y: 20, z: 0, dx: 5, dy: 35, dz: 25)]),
        boxes: [
            PlannedBox(step: 1, name: "Market kolisi", x: 5, y: 0, z: 0, dx: 30, dy: 30, dz: 40),
            PlannedBox(step: 2, name: "Kırılgan kutu", x: 35, y: 0, z: 0, dx: 30, dy: 30, dz: 30, fragile: true),
            PlannedBox(step: 3, name: "Büyük bavul", x: 65, y: 0, z: 0, dx: 28, dy: 70, dz: 45),
            PlannedBox(step: 4, name: "Orta bavul", x: 5, y: 30, z: 0, dx: 60, dy: 40, dz: 25),
            PlannedBox(step: 5, name: "Sırt çantası", x: 0, y: 30, z: 25, dx: 30, dy: 45, dz: 20),
            PlannedBox(step: 6, name: "Laptop çantası", x: 30, y: 30, z: 25, dx: 30, dy: 42, dz: 8),
            PlannedBox(step: 7, name: "Ayakkabı kutusu", x: 30, y: 30, z: 33, dx: 35, dy: 22, dz: 13),
        ],
        unplaced: [],
        volumeUtilization: 0.677
    )
}
