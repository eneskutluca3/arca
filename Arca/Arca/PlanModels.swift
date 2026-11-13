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
}

extension PackPlan {
    /// Gerçek algoritma çıktısı (uç nokta + benzetimli tavlama, tüm kısıtlar açık, 13.11.2026) — servis bağlanana kadar demo için.
    static let demo = PackPlan(
        trunk: TrunkShape(name: "Örnek kompakt hatchback", W: 100, D: 80, H: 50,
                          obstacles: [.init(x: 0, y: 25, z: 0, dx: 12, dy: 35, dz: 22),
                                      .init(x: 88, y: 25, z: 0, dx: 12, dy: 35, dz: 22)]),
        boxes: [
            PlannedBox(step: 1, name: "Orta bavul", x: 0, y: 0, z: 0, dx: 60, dy: 25, dz: 40),
            PlannedBox(step: 2, name: "Büyük bavul", x: 60, y: 0, z: 0, dx: 28, dy: 70, dz: 45),
            PlannedBox(step: 3, name: "Sırt çantası", x: 12, y: 25, z: 0, dx: 30, dy: 20, dz: 45),
            PlannedBox(step: 4, name: "Market kolisi", x: 12, y: 45, z: 0, dx: 40, dy: 30, dz: 30),
            PlannedBox(step: 5, name: "Laptop çantası", x: 52, y: 25, z: 0, dx: 8, dy: 30, dz: 42),
            PlannedBox(step: 6, name: "Ayakkabı kutusu", x: 12, y: 45, z: 30, dx: 22, dy: 35, dz: 13),
        ],
        unplaced: ["Kırılgan kutu"],
        volumeUtilization: 0.606,
        suggestions: [
            PlanSuggestion(itemName: "Kırılgan kutu", cabinPlace: "Ön yolcu ayak boşluğu", removals: [
                .init(removeNames: ["Market kolisi"], removedVolumeL: 36, removedCabinPlace: [nil]),
                .init(removeNames: ["Orta bavul"], removedVolumeL: 60, removedCabinPlace: [nil]),
                .init(removeNames: ["Büyük bavul"], removedVolumeL: 88.2, removedCabinPlace: [nil]),
            ])
        ]
    )
}
