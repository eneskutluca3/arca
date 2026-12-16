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
    // 16.12 akşam: temalar yeniden: nötr zemin + tek vurgu rengi. 'arca' anahtarı artık Orman; varsayılan Lacivert;
    // kaldırılan temaları (Klasik, Gül, Güneş, Sıcak gece, Mor gece) seçmiş olan Orman'a döner.
    case arca, kum, grafit, lacivert, pembe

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
        }
    }

    var subtitle: String {
        switch self {
        case .arca: "Derin yeşil, sakin nötr zemin"
        case .kum: "Sıcak kum, kiremit vurgu"
        case .grafit: "Gri tonlar, çelik mavisi"
        case .lacivert: "Mürekkep laciverti ve grafit"
        case .pembe: "Gül kurusu, nötr zemin"
        }
    }

    var palette: ThemePalette {
        switch self {
        case .arca:
            ThemePalette(background: Pair(light: 0xEEF2EF, dark: 0x0E1411), card: Pair(light: 0xFFFFFF, dark: 0x18201B),
                         bar: Pair(light: 0xEEF2EF, dark: 0x0E1411), accent: Pair(light: 0x2E6B4F, dark: 0x93C2A6),
                         action: Pair(light: 0x2E6B4F, dark: 0x6FA88A), onAction: Pair(light: 0xFFFFFF, dark: 0x0E1411),
                         sceneTop: Pair(light: 0xF6F8F6, dark: 0x1C2620), sceneBottom: Pair(light: 0xDCE3DE, dark: 0x0A0F0C))
        case .kum:
            ThemePalette(background: Pair(light: 0xF3EEE6, dark: 0x191613), card: Pair(light: 0xFFFCF7, dark: 0x24201C),
                         bar: Pair(light: 0xF3EEE6, dark: 0x191613), accent: Pair(light: 0xA9502A, dark: 0xE0906A),
                         action: Pair(light: 0xA9502A, dark: 0xD47E55), onAction: Pair(light: 0xFFFFFF, dark: 0x191613),
                         sceneTop: Pair(light: 0xFBF8F3, dark: 0x2A251F), sceneBottom: Pair(light: 0xE6DED2, dark: 0x12100E))
        case .grafit:
            ThemePalette(background: Pair(light: 0xF2F2F0, dark: 0x111214), card: Pair(light: 0xFFFFFF, dark: 0x1C1D20),
                         bar: Pair(light: 0xF2F2F0, dark: 0x111214), accent: Pair(light: 0x4A5560, dark: 0xB4BCC3),
                         action: Pair(light: 0x2A2E33, dark: 0xDADDE0), onAction: Pair(light: 0xFFFFFF, dark: 0x111214),
                         sceneTop: Pair(light: 0xF8F8F7, dark: 0x2A2B2F), sceneBottom: Pair(light: 0xDFDFDC, dark: 0x0B0C0D))
        case .lacivert:
            ThemePalette(background: Pair(light: 0xF1F1F3, dark: 0x0E1016), card: Pair(light: 0xFFFFFF, dark: 0x1A1D26),
                         bar: Pair(light: 0xF1F1F3, dark: 0x0E1016), accent: Pair(light: 0x2F3C5C, dark: 0xA6B2CC),
                         action: Pair(light: 0x232B40, dark: 0xCDD4E2), onAction: Pair(light: 0xFFFFFF, dark: 0x0E1016),
                         sceneTop: Pair(light: 0xF7F7F9, dark: 0x262A36), sceneBottom: Pair(light: 0xDCDDE3, dark: 0x090A0F))
        case .pembe:
            ThemePalette(background: Pair(light: 0xF6F1F1, dark: 0x161213), card: Pair(light: 0xFFFFFF, dark: 0x221B1D),
                         bar: Pair(light: 0xF6F1F1, dark: 0x161213), accent: Pair(light: 0x9C4560, dark: 0xE3A1B3),
                         action: Pair(light: 0x9C4560, dark: 0xD98CA2), onAction: Pair(light: 0xFFFFFF, dark: 0x161213),
                         sceneTop: Pair(light: 0xFBF7F7, dark: 0x2E2427), sceneBottom: Pair(light: 0xE9DEDF, dark: 0x0E0B0C))
        }
    }

    /// Eşya renk takımı: 3B plandaki eşyalar (valiz, koli, çanta, şekil alan) ve gerçek sorunlar için uyarı rengi
    /// (sığmadı, bagaj taştı). Listede ikonlar tek renk (vurgu); "ağır/kırılgan" renksiz.
    var kit: ItemKit {
        switch self {
        case .arca: ItemKit(suitcase: 0x5FC59F, box: 0x629BF0, bag: 0x9C7BF7, soft: 0x8CA3CC,
                              warning: Pair(light: 0xB54A1F, dark: 0xF08A5D), warningFill: 0xF08A5D)
        case .kum: ItemKit(suitcase: 0xC0623A, box: 0xD9A066, bag: 0x8E6E58, soft: 0xB8A898,
                              warning: Pair(light: 0xB42318, dark: 0xF47066), warningFill: 0xF47066)
        case .grafit: ItemKit(suitcase: 0x6B7680, box: 0x9AA3AB, bag: 0x4A5058, soft: 0xBFC4C8,
                              warning: Pair(light: 0xC2410C, dark: 0xFB923C), warningFill: 0xFB923C)
        case .lacivert: ItemKit(suitcase: 0x3E4C6E, box: 0x6F7FA0, bag: 0x9AA6BD, soft: 0xB8BFCC,
                              warning: Pair(light: 0xB45309, dark: 0xFBBF24), warningFill: 0xFBBF24)
        case .pembe: ItemKit(suitcase: 0xB85C78, box: 0xE3A1B3, bag: 0x8E6A8A, soft: 0xC9B3BA,
                              warning: Pair(light: 0xB45309, dark: 0xF5B84E), warningFill: 0xF5B84E)
        }
    }

    /// Tema seçicideki renk dairesi: temanın vurgu rengi (açık/koyu görünüme göre).
    var dot: Color {
        let pair = palette.accent
        return Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: pair.dark) : UIColor(hex: pair.light) })
    }

    /// Temanın vurgu renginin tonu (renk çubuğundaki yeri)
    var hue: Double {
        var h: CGFloat = 0
        UIColor(hex: palette.accent.light).getHue(&h, saturation: nil, brightness: nil, alpha: nil)
        return Double(h)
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
    static let hueKey = "themeHue"
    var theme: AppTheme {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: AppTheme.storageKey) }
    }
    /// Renk çubuğundan seçilen ton (0…1). nil ise hazır temalardan biri kullanılır (16.12).
    var hue: Double? {
        didSet { UserDefaults.standard.set(hue ?? -1, forKey: Self.hueKey) }
    }
    private init() {
        theme = AppTheme(rawValue: UserDefaults.standard.string(forKey: AppTheme.storageKey) ?? "") ?? .lacivert
        let h = UserDefaults.standard.object(forKey: Self.hueKey) as? Double ?? -1
        hue = h >= 0 ? h : nil
    }

    var palette: ThemePalette { hue.map(ThemeGen.palette) ?? theme.palette }
    /// Uyarı (bagaj dolu, sığmadı) ayrı bir turuncu/kırmızı değil: temanın kendi vurgusunun daha koyu ve
    /// doygun hâli (açıkta) / daha parlak hâli (koyuda). Böylece her temada o temanın rengine uyar (16.12).
    var kit: ItemKit {
        let a = palette.accent
        let w = Pair(light: ThemeGen.shade(a.light, s: 1.25, b: 0.80), dark: ThemeGen.shade(a.dark, s: 1.3, b: 1.12))
        // 3B eşya renkleri (16.12): neon yerine temanın vurgu tonunun koyu-açık ailesi. Doygunluk sınırlı;
        // türler birbirinden açıklıkla ayrılır (valiz koyu, koli açık, çanta en koyu, yumuşak en açık).
        var h: CGFloat = 0, sat: CGFloat = 0, br: CGFloat = 0, al: CGFloat = 0
        UIColor(hex: a.light).getHue(&h, saturation: &sat, brightness: &br, alpha: &al)
        let hh = Double(h), ss = min(Double(sat), 0.55)
        return ItemKit(suitcase: ThemeGen.hex(hh, ss * 0.85, 0.58),
                       box: ThemeGen.hex(hh + 0.025, ss * 0.55, 0.80),
                       bag: ThemeGen.hex(hh - 0.025, ss * 0.75, 0.42),
                       soft: ThemeGen.hex(hh, ss * 0.30, 0.90),
                       warning: w, warningFill: w.dark)
    }
    var title: String { hue == nil ? theme.title : "Özel renk" }
    var isPreset: Bool { hue == nil }
    /// Çubuktaki tutamacın yeri
    var currentHue: Double { hue ?? theme.hue }

    func choose(_ th: AppTheme) { theme = th; hue = nil }

    /// Çubukta kaydırılan yer: hazır temanın tonuna çok yakınsa o temaya oturur, değilse o tondan tema üretilir.
    func pick(hue h: Double) {
        if let th = AppTheme.allCases.min(by: { abs($0.hue - h) < abs($1.hue - h) }), abs(th.hue - h) < 0.012 {
            if theme != th || hue != nil { choose(th) }
        } else {
            hue = h
        }
    }
}

/// Tek bir tondan tema üretir: neredeyse nötr zemin, o tonda tek vurgu rengi (hazır temalarla aynı mantık).
enum ThemeGen {
    static func hex(_ h: Double, _ s: Double, _ b: Double) -> UInt32 {
        var x = h.truncatingRemainder(dividingBy: 1); if x < 0 { x += 1 }
        var r: CGFloat = 0, g: CGFloat = 0, bl: CGFloat = 0, a: CGFloat = 0
        UIColor(hue: CGFloat(x), saturation: CGFloat(s), brightness: CGFloat(b), alpha: 1)
            .getRed(&r, green: &g, blue: &bl, alpha: &a)
        func c(_ v: CGFloat) -> UInt32 { UInt32((min(max(v, 0), 1) * 255).rounded()) }
        return c(r) << 16 | c(g) << 8 | c(bl)
    }
    static func palette(_ h: Double) -> ThemePalette {
        let bg = Pair(light: hex(h, 0.05, 0.955), dark: hex(h, 0.25, 0.075))
        let accent = Pair(light: hex(h, 0.62, 0.60), dark: hex(h, 0.52, 0.80))
        return ThemePalette(background: bg, card: Pair(light: 0xFFFFFF, dark: hex(h, 0.18, 0.13)),
                            bar: bg, accent: accent,
                            action: Pair(light: accent.light, dark: hex(h, 0.55, 0.72)),
                            onAction: Pair(light: 0xFFFFFF, dark: bg.dark),
                            sceneTop: Pair(light: hex(h, 0.02, 0.975), dark: hex(h, 0.15, 0.16)),
                            sceneBottom: Pair(light: hex(h, 0.07, 0.89), dark: hex(h, 0.25, 0.05)))
    }
    static func kit(_ h: Double) -> ItemKit {
        // uyarı rengi vurguyla karışmasın: turuncu tonlarda kırmızı, kırmızı/pembe tonlarda kehribar, diğerlerinde turuncu
        let w: Pair
        if h >= 0.03 && h < 0.15 { w = Pair(light: 0xB42318, dark: 0xF47066) }
        else if h < 0.03 || h >= 0.88 { w = Pair(light: 0xB45309, dark: 0xFBBF24) }
        else { w = Pair(light: 0xC2410C, dark: 0xFB923C) }
        return ItemKit(suitcase: hex(h, 0.50, 0.70), box: hex(h + 0.07, 0.38, 0.82),
                       bag: hex(h - 0.07, 0.35, 0.55), soft: hex(h, 0.12, 0.76),
                       warning: w, warningFill: w.dark)
    }
    /// Bir rengin doygunluğunu ve parlaklığını çarpanla değiştirir (ton aynı kalır).
    static func shade(_ c: UInt32, s sm: Double, b bm: Double) -> UInt32 {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(hex: c).getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return hex(Double(h), min(Double(s) * sm, 1), min(Double(b) * bm, 1))
    }
    /// Çubuktaki renk: açık ve koyu modda aynı, orta parlaklıkta dolgun ton (16.12: açıkta fazla koyu,
    /// koyuda pastel duruyordu)
    static func preview(_ h: Double) -> Color { Color(hex: hex(h, 0.55, 0.74)) }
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
