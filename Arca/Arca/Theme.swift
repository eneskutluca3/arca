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
    // 16.12: Sıcak gece kaldırıldı; onu seçmiş olan Arca'ya döner
    case arca, klasik, gunes, morGece, gul

    var id: String { rawValue }
    static let storageKey = "appTheme"

    /// Seçili tema. ThemeStore gözlemlenebilir olduğu için renkleri okuyan her ekran tema değişince
    /// kendiliğinden yeniden çizilir (16.12: Ayarlar açıkken de anında uygulanır).
    static var current: AppTheme { ThemeStore.shared.theme }

    var title: String {
        switch self {
        case .arca: "Arca"
        case .klasik: "Klasik"
        case .gunes: "Güneş"
        case .morGece: "Mor gece"
        case .gul: "Gül"
        }
    }

    var subtitle: String {
        switch self {
        case .arca: "Logodan: lacivert ve su yeşili"
        case .klasik: "Nötr gri ve mavi (VS Code Dark+ esinli)"
        case .gunes: "Krem ve petrol mavisi (Solarized esinli)"
        case .morGece: "Lavanta ve pembe tonlar (Dracula esinli)"
        case .gul: "Pudra ve gül pembesi (Rosé Pine esinli)"
        }
    }

    var palette: ThemePalette {
        switch self {
        case .arca:
            ThemePalette(background: Pair(light: 0xD2E0F5, dark: 0x030B26), card: Pair(light: 0xE6EEFB, dark: 0x0C1A45),
                         bar: Pair(light: 0xD2E0F5, dark: 0x0A1638), accent: Pair(light: 0x2B67DB, dark: 0x3F82EE),
                         action: Pair(light: 0x5FC59F, dark: 0x36A27E), onAction: Pair(light: 0x0B1A45, dark: 0xFFFFFF),
                         sceneTop: Pair(light: 0xEAF1FC, dark: 0x13245A), sceneBottom: Pair(light: 0xC8D8F1, dark: 0x050E2E))
        case .klasik:
            ThemePalette(background: Pair(light: 0xEDEDED, dark: 0x1E1E1E), card: Pair(light: 0xFAFAFA, dark: 0x2A2A2C),
                         bar: Pair(light: 0xEDEDED, dark: 0x252526), accent: Pair(light: 0x005FB8, dark: 0x3794FF),
                         action: Pair(light: 0x007ACC, dark: 0x0E639C), onAction: Pair(light: 0xFFFFFF, dark: 0xFFFFFF),
                         sceneTop: Pair(light: 0xF6F6F6, dark: 0x37373D), sceneBottom: Pair(light: 0xDCDCDC, dark: 0x18181A))
        case .gunes:
            ThemePalette(background: Pair(light: 0xEEE8D5, dark: 0x002B36), card: Pair(light: 0xFDF6E3, dark: 0x073642),
                         bar: Pair(light: 0xEEE8D5, dark: 0x03313D), accent: Pair(light: 0x1F6FA8, dark: 0x4CA3E0),
                         action: Pair(light: 0x2AA198, dark: 0x2AA198), onAction: Pair(light: 0x002B36, dark: 0x002B36),
                         sceneTop: Pair(light: 0xFDF6E3, dark: 0x0B4452), sceneBottom: Pair(light: 0xE2DBC4, dark: 0x00222B))
        case .morGece:
            ThemePalette(background: Pair(light: 0xE9E6F5, dark: 0x21222C), card: Pair(light: 0xF7F5FD, dark: 0x343746),
                         bar: Pair(light: 0xE9E6F5, dark: 0x282A36), accent: Pair(light: 0xA8367A, dark: 0xF29BCB),
                         action: Pair(light: 0x7354D6, dark: 0xA88CF5), onAction: Pair(light: 0xFFFFFF, dark: 0x1E1F29),
                         sceneTop: Pair(light: 0xF5F3FC, dark: 0x3B3E51), sceneBottom: Pair(light: 0xD9D4EE, dark: 0x1A1B23))
        case .gul:
            ThemePalette(background: Pair(light: 0xF2E4E4, dark: 0x191724), card: Pair(light: 0xFFF7F6, dark: 0x26233A),
                         bar: Pair(light: 0xF2E4E4, dark: 0x1F1D2E), accent: Pair(light: 0xA4506A, dark: 0xEBBCBA),
                         action: Pair(light: 0xE58FA6, dark: 0xEB6F92), onAction: Pair(light: 0x2A1E2E, dark: 0x191724),
                         sceneTop: Pair(light: 0xFCF3F2, dark: 0x2D2A45), sceneBottom: Pair(light: 0xE6CFD1, dark: 0x13111C))
        }
    }

    /// Ayarlar'daki küçük önizleme için (zemin, kart, vurgu, düğme) — koyu hâlleri
    /// Eşya renk takımı (16.12): valiz, koli, çanta, şekil alan + tek uyarı rengi. Liste ikonları, rozetler,
    /// uyarılar ve 3B sahnedeki eşyalar bu takımdan boyanır; tema başına 5 renkten fazlası yok.
    /// Arca'nın takımı uygulamanın önceki renkleriyle birebir aynı (yerleştirme ekranı değişmesin diye).
    // 16.12: uyarı rengi temanın kendi paletinden: Arca turuncu (logodaki stop lambaları), Klasik VS Code
    // uyarı sarısı, Güneş Solarized eflatunu, Mor gece Dracula sarısı, Gül Rosé Pine altını.
    // Yazı olarak kullanılan tonların kart üstünde kontrastı ≥ 4,5 (Güneş koyu 5,0).
    var kit: ItemKit {
        switch self {
        case .arca:      ItemKit(suitcase: 0x5FC59F, box: 0x629BF0, bag: 0x9C7BF7, soft: 0x8CA3CC,
                                 warning: Pair(light: 0xAD4A08, dark: 0xF59E3B), warningFill: 0xF28C26)
        case .klasik:    ItemKit(suitcase: 0x4EC9B0, box: 0x569CD6, bag: 0xC586C0, soft: 0x9DA5B4,
                                 warning: Pair(light: 0x8A6A00, dark: 0xCCA700), warningFill: 0xCCA700)
        case .gunes:     ItemKit(suitcase: 0x2AA198, box: 0x268BD2, bag: 0x6C71C4, soft: 0x93A1A1,
                                 warning: Pair(light: 0xB52D6E, dark: 0xF07AB5), warningFill: 0xD33682)
        case .morGece:   ItemKit(suitcase: 0xA88CF5, box: 0x8BE9FD, bag: 0xF29BCB, soft: 0x9AA0BF,
                                 warning: Pair(light: 0x7A6A00, dark: 0xF1FA8C), warningFill: 0xE6EE7A)
        case .gul:       ItemKit(suitcase: 0xD7827E, box: 0x56949F, bag: 0x907AA9, soft: 0x9893A5,
                                 warning: Pair(light: 0x8F5E17, dark: 0xF6C177), warningFill: 0xEA9D34)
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
