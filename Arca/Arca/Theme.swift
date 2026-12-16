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
    // 16.12 akşam: nötr zemin + tek vurgu rengi. 'arca' anahtarı Orman; varsayılan Lacivert. Kaldırılan
    // temaları (Klasik, Gül, Güneş, Sıcak gece, Mor gece, Kum) seçmiş olan Lacivert'e döner.
    case siyahBeyaz, arca, grafit, lacivert, pembe

    var id: String { rawValue }
    static let storageKey = "appTheme"

    static var current: AppTheme { ThemeStore.shared.theme }

    var title: String {
        switch self {
        case .siyahBeyaz: "Siyah beyaz"
        case .arca: "Orman"
        case .grafit: "Grafit"
        case .lacivert: "Lacivert"
        case .pembe: "Pembe"
        }
    }

    var subtitle: String {
        switch self {
        case .siyahBeyaz: "Renk yok: siyah, beyaz ve griler"
        case .arca: "Derin yeşil, sakin nötr zemin"
        case .grafit: "Gri tonlar, antrasit"
        case .lacivert: "Mürekkep laciverti, nötr zemin"
        case .pembe: "Gül kurusu, nötr zemin"
        }
    }

    /// Renk çubuğunda yeri olmayan nötr tema (renk tonu yok)
    var isNeutral: Bool { self == .siyahBeyaz }

    /// Seçicideki daire: açık ve koyu modda aynı, orta tonlu temsil rengi (16.12)
    /// Renk çubuğunda yeri olan tema (renkli olanlar). Siyah beyaz ve Grafit nötr: çubukta yerleri yok.
    var onBar: Bool { self != .siyahBeyaz && self != .grafit }

    /// Seçicideki daire (16.12 gece): renkli temaların dairesi renk çubuğunun o temanın yerindeki rengiyle
    /// birebir aynı; böylece daireler çubuktan alınmış gibi durur. Nötr temalar sabit gri/siyah.
    var dot: Color {
        switch self {
        case .siyahBeyaz: Color(hex: 0x222222)
        case .grafit: Color(hex: 0x6B747C)
        default: ThemeGen.preview(hue)
        }
    }

    var palette: ThemePalette {
        switch self {
        case .siyahBeyaz:
            ThemePalette(background: Pair(light: 0xF2F2F2, dark: 0x000000), card: Pair(light: 0xFFFFFF, dark: 0x1C1C1C),
                         bar: Pair(light: 0xF2F2F2, dark: 0x000000), accent: Pair(light: 0x111111, dark: 0xF2F2F2),
                         action: Pair(light: 0x111111, dark: 0xF2F2F2), onAction: Pair(light: 0xFFFFFF, dark: 0x000000),
                         sceneTop: Pair(light: 0xFAFAFA, dark: 0x202020), sceneBottom: Pair(light: 0xE2E2E2, dark: 0x080808))
        case .arca:
            ThemePalette(background: Pair(light: 0xEEF2EF, dark: 0x101211), card: Pair(light: 0xFFFFFF, dark: 0x1C1F1D),
                         bar: Pair(light: 0xEEF2EF, dark: 0x101211), accent: Pair(light: 0x2F7A57, dark: 0x6DB08A),
                         action: Pair(light: 0x2F7A57, dark: 0x5FA07D), onAction: Pair(light: 0xFFFFFF, dark: 0x101211),
                         sceneTop: Pair(light: 0xF6F8F6, dark: 0x222624), sceneBottom: Pair(light: 0xDCE3DE, dark: 0x090A09))
        case .grafit:
            ThemePalette(background: Pair(light: 0xF2F2F0, dark: 0x121213), card: Pair(light: 0xFFFFFF, dark: 0x1E1E20),
                         bar: Pair(light: 0xF2F2F0, dark: 0x121213), accent: Pair(light: 0x4A5560, dark: 0xA3ABB3),
                         action: Pair(light: 0x2A2E33, dark: 0xDADDE0), onAction: Pair(light: 0xFFFFFF, dark: 0x121213),
                         sceneTop: Pair(light: 0xF8F8F7, dark: 0x242426), sceneBottom: Pair(light: 0xDFDFDC, dark: 0x0A0A0B))
        case .lacivert:
            ThemePalette(background: Pair(light: 0xF1F1F3, dark: 0x111214), card: Pair(light: 0xFFFFFF, dark: 0x1D1E22),
                         bar: Pair(light: 0xF1F1F3, dark: 0x111214), accent: Pair(light: 0x34497A, dark: 0x8299CC),
                         action: Pair(light: 0x2A3B63, dark: 0x7F95C8), onAction: Pair(light: 0xFFFFFF, dark: 0x111214),
                         sceneTop: Pair(light: 0xF7F7F9, dark: 0x24252A), sceneBottom: Pair(light: 0xDCDDE3, dark: 0x09090B))
        case .pembe:
            ThemePalette(background: Pair(light: 0xF6F1F1, dark: 0x131112), card: Pair(light: 0xFFFFFF, dark: 0x201D1E),
                         bar: Pair(light: 0xF6F1F1, dark: 0x131112), accent: Pair(light: 0xB0506E, dark: 0xD97A97),
                         action: Pair(light: 0xB0506E, dark: 0xD06F8D), onAction: Pair(light: 0xFFFFFF, dark: 0x131112),
                         sceneTop: Pair(light: 0xFBF7F7, dark: 0x262224), sceneBottom: Pair(light: 0xE9DEDF, dark: 0x0A0909))
        }
    }

    /// Eşya ve uyarı renkleri ThemeStore.kit içinde temanın vurgusundan türetilir.
    var kit: ItemKit { ThemeGen.kit(hue) }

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
        // 16.12 gece (bir kez): yeni varsayılanlara dön — tema Lacivert, görünüm Telefona göre
        let d = UserDefaults.standard
        if !d.bool(forKey: "defaults_1612") {
            d.set(AppTheme.lacivert.rawValue, forKey: AppTheme.storageKey)
            d.set(-1.0, forKey: Self.hueKey)
            d.set(AppearanceMode.system.rawValue, forKey: AppearanceMode.storageKey)
            d.set(true, forKey: "defaults_1612")
        }
        theme = AppTheme(rawValue: UserDefaults.standard.string(forKey: AppTheme.storageKey) ?? "") ?? .lacivert
        let h = UserDefaults.standard.object(forKey: Self.hueKey) as? Double ?? -1
        hue = h >= 0 ? h : nil
    }

    var palette: ThemePalette {
        if let h = hue { return ThemeGen.palette(h) }
        return theme.palette
    }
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
    /// Tema her değiştiğinde değişen anahtar: UIKit tabanlı denetimleri (menü seçici vb.) yeniden kurmak için
    var key: String { "\(theme.rawValue)-\(hue ?? -1)" }
    /// Çubuktaki tutamacın yeri
    var currentHue: Double { hue ?? theme.hue }

    func choose(_ th: AppTheme) { theme = th; hue = nil }

    /// Çubukta kaydırılan yer: hazır temanın tonuna çok yakınsa o temaya oturur, değilse o tondan tema üretilir.
    func pick(hue h: Double) {
        if let th = AppTheme.allCases.filter({ $0.onBar }).min(by: { abs($0.hue - h) < abs($1.hue - h) }), abs(th.hue - h) < 0.012 {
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
        let bg = Pair(light: hex(h, 0.05, 0.955), dark: hex(h, 0.07, 0.075))
        let accent = Pair(light: hex(h, 0.62, 0.60), dark: hex(h, 0.52, 0.80))
        return ThemePalette(background: bg, card: Pair(light: 0xFFFFFF, dark: hex(h, 0.07, 0.125)),
                            bar: bg, accent: accent,
                            action: Pair(light: accent.light, dark: hex(h, 0.55, 0.72)),
                            onAction: Pair(light: 0xFFFFFF, dark: bg.dark),
                            sceneTop: Pair(light: hex(h, 0.02, 0.975), dark: hex(h, 0.06, 0.15)),
                            sceneBottom: Pair(light: hex(h, 0.07, 0.89), dark: hex(h, 0.06, 0.04)))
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
    static func preview(_ h: Double) -> Color { Color(hex: hex(h, 0.50, 0.60)) }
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
