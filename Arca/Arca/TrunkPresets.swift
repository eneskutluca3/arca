//
//  TrunkPresets.swift
//  Arca
//
//  Seçilebilir bagajlar. (H5: 20+ araçlık SQLite veritabanı gelince bu liste oradan dolacak.)
//  "Özel" seçeneğinde kullanıcı ölçüleri kendisi girer.
//

import Foundation

struct TrunkPreset: Identifiable, Hashable {
    let id: String
    let name: String
    let W: Double, D: Double, H: Double
    let archThickness: Double      // her yanda davlumbaz kalınlığı (cm), 0 = yok
    let note: String

    var shape: TrunkShape { TrunkPreset.shape(name: name, W: W, D: D, H: H, arch: archThickness) }

    /// Davlumbaz konumu bilinmediğinde kullanılan varsayım (raporda belirtilir):
    /// derinliğin %27'sinden başlar, derinliğin %47'si kadar uzar, yüksekliği min(25 cm, H/2).
    static func shape(name: String, W: Double, D: Double, H: Double, arch: Double) -> TrunkShape {
        var obs: [TrunkShape.Obstacle] = []
        if arch > 0 {
            let y = (D * 0.27).rounded(), len = (D * 0.47).rounded(), h = min(25, H / 2)
            obs = [.init(x: 0, y: y, z: 0, dx: arch, dy: len, dz: h),
                   .init(x: W - arch, y: y, z: 0, dx: arch, dy: len, dz: h)]
        }
        return TrunkShape(name: name, W: W, D: D, H: H, obstacles: obs)
    }

    static let all: [TrunkPreset] = [
        TrunkPreset(id: "demo-hatch", name: "Küçük hatchback (sıkışık örnek)", W: 100, D: 75, H: 52, archThickness: 5,
                    note: "Yaklaşık ölçüler; 8 örnek eşyanın hepsi sığmaz"),
        TrunkPreset(id: "test-large", name: "Deney bagajı 100×90×50", W: 100, D: 90, H: 50, archThickness: 15,
                    note: "Deneylerde kullanılan bagaj"),
        TrunkPreset(id: "test-small", name: "Küçük bagaj 80×60×45", W: 80, D: 60, H: 45, archThickness: 12,
                    note: "Sıkışık deney bagajı"),
    ]

    static func find(_ id: String) -> TrunkPreset? { all.first { $0.id == id } }
}
