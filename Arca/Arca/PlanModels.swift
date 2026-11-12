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

struct PackPlan: Codable, Equatable {
    var trunk: TrunkShape
    var boxes: [PlannedBox]
    var unplaced: [String]
    var volumeUtilization: Double
}

extension PackPlan {
    /// Gerçek algoritma çıktısı (server/arca/packing.py, 12.11.2026) — servis bağlanana kadar demo için.
    static let demo = PackPlan(
        trunk: TrunkShape(name: "Örnek kompakt hatchback", W: 100, D: 80, H: 50,
                          obstacles: [.init(x: 0, y: 25, z: 0, dx: 12, dy: 35, dz: 22),
                                      .init(x: 88, y: 25, z: 0, dx: 12, dy: 35, dz: 22)]),
        boxes: [
            PlannedBox(step: 1, name: "Büyük bavul", x: 12, y: 0, z: 0, dx: 70, dy: 45, dz: 28),
            PlannedBox(step: 2, name: "Orta bavul", x: 12, y: 45, z: 0, dx: 60, dy: 25, dz: 40),
            PlannedBox(step: 3, name: "Sırt çantası", x: 0, y: 0, z: 28, dx: 45, dy: 30, dz: 20),
            PlannedBox(step: 4, name: "Laptop çantası", x: 72, y: 45, z: 0, dx: 8, dy: 30, dz: 42),
            PlannedBox(step: 5, name: "Ayakkabı kutusu", x: 82, y: 0, z: 0, dx: 13, dy: 22, dz: 35),
        ],
        unplaced: ["Market kolisi", "Kırılgan kutu"],
        volumeUtilization: 0.512
    )
}
