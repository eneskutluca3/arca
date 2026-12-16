//
//  Theme.swift
//  Arca
//
//  Tema seçimi (16.12, Enes'in isteği; VS Code'un renk temalarından esinlenildi). Tema yalnız arayüz
//  renklerini değiştirir: zemin, kartlar, vurgu, ana eylem düğmesi ve 3B sahnenin arka planı. Logo, açılış
//  ekranı ve eşya renkleri (bavul yeşil, koli mavi…) her temada aynı kalır; uyarı (turuncu) ve hata (kırmızı)
//  renkleri de değişmez. Her temanın açık ve koyu hâli vardır.
//

import SwiftUI
import UIKit

/// (açık mod, koyu mod) renk çifti, 0xRRGGBB
struct Pair { let light: UInt32; let dark: UInt32 }

struct ItemKit {
    let suitcase: UInt32
    let box: UInt32
    let bag: UInt32
    let soft: UInt32
    let warning: Pair        // uyarı yazıları (açıkta okunur koyu ton)
    let warningFill: UInt32  // rozet ve 3B etiket dolgusu
}

struct ThemePalette {
    let background: Pair
    let card: Pair
    let bar: Pair
    let accent: Pair        // dokunulabilir öğeler, bağlantılar
    let action: Pair        // ana eylem düğmesi
    let onAction: Pair      // ana düğmenin yazısı
    let sceneTop: Pair      // 3B sahne arka planı (üst → alt)
    let sceneBottom: Pair
}

enum AppTheme: String, CaseIterable, Identifiable {
    // 16.12 akşam: temalar yeniden: nötr zemin + tek vurgu rengi. 'arca' anahtarı artık Orman (varsayılan);
    // kaldırılan temaları (Klasik, Gül, Güneş, Sıcak gece) seçmiş olan Orman'a döner.
    case arca, kum, grafit, lacivert, pembe, morGece

    var id: String { rawValue }
    static let storageKey = "appTheme"

    /// Seçili tema. ThemeStore gözlemlenebilir olduğu için renkleri okuyan her ekran tema değişince
    /// kendiliğinden yeniden çizilir (16.12: Ayarlar açıkken de anında uygulanır).
    static var current: AppTheme { ThemeStore.shared.theme }

    var title: String {
        switch self {
        case .arca: "Orman"
        case .kum: "Kum"
        case .grafit: "Grafit"
        case .lacivert: "Lacivert"
        case .pembe: "Pembe"
        case .morGece: "Mor gece"
        }
    }

    var subtitle: String {
        switch self {
        case .arca: "Derin yeşil, sakin nötr zemin"
        case .kum: "Sıcak kum, kiremit vurgu"
        case .grafit: "Gri tonlar, çelik mavisi"
        case .lacivert: "Mürekkep laciverti ve grafit"
        case .pembe: "Gül kurusu, nötr zemin"
        case .morGece: "Lavanta ve pembe tonlar (Dracula esinli)"
        }
    }

    var palette: ThemePalette {
        switch self {
        case .arca:
            ThemePalette(background: Pair(light: 0xEEF2EF, dark: 0x0E1411), card: Pair(light: 0xFFFFFF, dark: 0x18201B),
                         bar: Pair(light: 0xEEF2EF, dark: 0x0E1411), accent: Pair(light: 0x2E6B4F, dark: 0x7CC4A0),
                         action: Pair(light: 0x2E6B4F, dark: 0x4FA27C), onAction: Pair(light: 0xFFFFFF, dark: 0x0E1411),
                         sceneTop: Pair(light: 0xF6F8F6, dark: 0x1C2620), sceneBottom: Pair(light: 0xDCE3DE, dark: 0x0A0F0C))
        case .kum:
            ThemePalette(background: Pair(light: 0xF3EEE6, dark: 0x191613), card: Pair(light: 0xFFFCF7, dark: 0x24201C),
                         bar: Pair(light: 0xF3EEE6, dark: 0x191613), accent: Pair(light: 0xA9502A, dark: 0xE0906A),
                         action: Pair(light: 0xA9502A, dark: 0xD47E55), onAction: Pair(light: 0xFFFFFF, dark: 0x191613),
                         sceneTop: Pair(light: 0xFBF8F3, dark: 0x2A251F), sceneBottom: Pair(light: 0xE6DED2, dark: 0x12100E))
        case .grafit:
            ThemePalette(background: Pair(light: 0xF2F2F0, dark: 0x111214), card: Pair(light: 0xFFFFFF, dark: 0x1C1D20),
                         bar: Pair(light: 0xF2F2F0, dark: 0x111214), accent: Pair(light: 0x2F5F8A, dark: 0x8DB3D9),
                         action: Pair(light: 0x1F2937, dark: 0xE5E7EB), onAction: Pair(light: 0xFFFFFF, dark: 0x111214),
                         sceneTop: Pair(light: 0xF8F8F7, dark: 0x2A2B2F), sceneBottom: Pair(light: 0xDFDFDC, dark: 0x0B0C0D))
        case .lacivert:
            ThemePalette(background: Pair(light: 0xF1F1F3, dark: 0x0E1016), card: Pair(light: 0xFFFFFF, dark: 0x1A1D26),
                         bar: Pair(light: 0xF1F1F3, dark: 0x0E1016), accent: Pair(light: 0x3A4560, dark: 0xAEB6C8),
                         action: Pair(light: 0x1E2638, dark: 0xD5DAE5), onAction: Pair(light: 0xFFFFFF, dark: 0x0E1016),
                         sceneTop: Pair(light: 0xF7F7F9, dark: 0x262A36), sceneBottom: Pair(light: 0xDCDDE3, dark: 0x090A0F))
        case .pembe:
            ThemePalette(background: Pair(light: 0xF6F1F1, dark: 0x161213), card: Pair(light: 0xFFFFFF, dark: 0x221B1D),
                         bar: Pair(light: 0xF6F1F1, dark: 0x161213), accent: Pair(light: 0x9C4560, dark: 0xE3A1B3),
                         action: Pair(light: 0x9C4560, dark: 0xD98CA2), onAction: Pair(light: 0xFFFFFF, dark: 0x161213),
                         sceneTop: Pair(light: 0xFBF7F7, dark: 0x2E2427), sceneBottom: Pair(light: 0xE9DEDF, dark: 0x0E0B0C))
        case .morGece:
            ThemePalette(background: Pair(light: 0xE9E6F5, dark: 0x21222C), card: Pair(light: 0xF7F5FD, dark: 0x343746),
                         bar: Pair(light: 0xE9E6F5, dark: 0x21222C), accent: Pair(light: 0xA8367A, dark: 0xF29BCB),
                         action: Pair(light: 0x7354D6, dark: 0xA88CF5), onAction: Pair(light: 0xFFFFFF, dark: 0x1E1F29),
                         sceneTop: Pair(light: 0xF5F3FC, dark: 0x3B3E51), sceneBottom: Pair(light: 0xD9D4EE, dark: 0x1A1B23))
        }
    }

    /// Eşya renk takımı: 3B plandaki eşyalar (valiz, koli, çanta, şekil alan) ve gerçek sorunlar için uyarı rengi
    /// (sığmadı, bagaj taştı). Listede ikonlar tek renk (vurgu); "ağır/kırılgan" renksiz.
    var kit: ItemKit {
        switch self {
        case .arca: ItemKit(suitcase: 0x5FC59F, box: 0x629BF0, bag: 0x9C7BF7, soft: 0x8CA3CC,
                              warning: Pair(light: 0xA8541A, dark: 0xE8A15E), warningFill: 0xE8A15E)
        case .kum: ItemKit(suitcase: 0xC0623A, box: 0xD9A066, bag: 0x8E6E58, soft: 0xB8A898,
                              warning: Pair(light: 0x8C6400, dark: 0xE6B85C), warningFill: 0xE6B85C)
        case .grafit: ItemKit(suitcase: 0x5B7FA3, box: 0x8FA9C2, bag: 0x6E6E78, soft: 0xA8ACB4,
                              warning: Pair(light: 0xB4531A, dark: 0xF0A35E), warningFill: 0xF0A35E)
        case .lacivert: ItemKit(suitcase: 0x3A4560, box: 0x6F7FA0, bag: 0x9AA6BD, soft: 0xB8BFCC,
                              warning: Pair(light: 0xB05A12, dark: 0xF0A35E), warningFill: 0xF0A35E)
        case .pembe: ItemKit(suitcase: 0xB85C78, box: 0xE3A1B3, bag: 0x8E6A8A, soft: 0xC9B3BA,
                              warning: Pair(light: 0x9A5B12, dark: 0xE9B26A), warningFill: 0xE9B26A)
        case .morGece: ItemKit(suitcase: 0xA88CF5, box: 0x8BE9FD, bag: 0xF29BCB, soft: 0x9AA0BF,
                              warning: Pair(light: 0x7A6A00, dark: 0xF1FA8C), warningFill: 0xE6EE7A)
        }
    }

    var swatch: [Color] {
        let p = palette
        // görünüme göre açık ya da koyu tonları gösterir (16.12)
        return [p.background, p.card, p.accent, p.action].map { pair in
            Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: pair.dark) : UIColor(hex: pair.light) })
        }
    }
}

extension Color {
    init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(UIColor(hex: hex, alpha: alpha))
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }
}

@Observable
final class ThemeStore {
    static let shared = ThemeStore()
    var theme: AppTheme {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: AppTheme.storageKey) }
    }
    private init() {
        theme = AppTheme(rawValue: UserDefaults.standard.string(forKey: AppTheme.storageKey) ?? "") ?? .arca
    }
}

/// Görünüm modu: telefonun ayarına uy, hep açık ya da hep koyu
enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    static let storageKey = "appearanceMode"
    var title: String {
        switch self {
        case .system: "Telefona göre"
        case .light: "Açık"
        case .dark: "Koyu"
        }
    }
    var uiStyle: UIUserInterfaceStyle {
        switch self {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
    }

    /// Görünümü pencerenin kendisine uygular (16.12). SwiftUI'nin preferredColorScheme(nil)'i
    /// "Telefona göre"ye dönerken açık sayfayı ve arka ekranı farklı bırakabiliyordu; pencere
    /// düzeyinde ayarlanınca açık sayfalar dahil her şey aynı anda değişir.
    static func apply(rawValue: String, animated: Bool = true) {
        let style = (AppearanceMode(rawValue: rawValue) ?? .system).uiStyle
        for scene in UIApplication.shared.connectedScenes {
            guard let ws = scene as? UIWindowScene else { continue }
            for window in ws.windows where window.overrideUserInterfaceStyle != style {
                if animated {
                    UIView.transition(with: window, duration: 0.25, options: .transitionCrossDissolve) {
                        window.overrideUserInterfaceStyle = style
                    }
                } else {
                    window.overrideUserInterfaceStyle = style
                }
            }
        }
    }
}
