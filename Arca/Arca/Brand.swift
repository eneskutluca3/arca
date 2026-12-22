//
//  Brand.swift
//  Arca
//
//  Logodan alınan marka renkleri (14.12). Vurgu rengi (AccentColor) açık modda #2B67DB, koyu modda #3F82EE:
//  logodaki açık mavinin (#629BF0) beyaz yazıyla okunabilir koyu tonları.
//

import SwiftUI
import UIKit

enum Brand {
    /// Logodaki lacivert zemin (#001D77) ve bir ton açığı — marka yüzeyleri (araç kartı ikonu vb.)
    static let navy = Color(red: 0 / 255, green: 29 / 255, blue: 119 / 255)
    static let navyLight = Color(red: 27 / 255, green: 63 / 255, blue: 160 / 255)
    /// Logodaki kutuların açık mavisi (#629BF0)
    static let sky = Color(red: 98 / 255, green: 155 / 255, blue: 240 / 255)
    /// Logodaki bavul ve kolinin yeşili (#5FC59F; 14.12'de turuncudan değiştirildi). Ana eylem düğmesi (15.12):
    /// açık modda bu açık yeşil + lacivert yazı, koyu modda #36A27E + beyaz yazı. Eski not: beyaz yazının
    /// okunduğu tonu (#36A27E; kalın yazıda kontrast 3,2:1) — ana eylem düğmesi
    static let green = Color(red: 95 / 255, green: 197 / 255, blue: 159 / 255)
    /// Ana eylem düğmesi ve yazısı (16.12: seçili temadan; Arca temasında açıkta açık yeşil + lacivert yazı,
    /// koyuda #36A27E + beyaz yazı). Ad geriye uyum için "greenDeep" kaldı.
    static var greenDeep: Color { t(\.action) }
    static var onAction: Color { t(\.onAction) }
    /// Dokunulabilir öğeler (seçili temanın vurgu rengi)
    static var accent: Color { t(\.accent) }
    /// "Tamam / sığdı / hazır" anlamındaki yazı ve işaretler: açıkta koyu (okunur), koyuda logodaki yeşil
    static let success = dyn(0x1F8A66, 0x5FC59F)
    /// Sırt/spor çantası: yeşil bavullarla karışmasın diye lila
    static let lilac = Color(red: 156 / 255, green: 123 / 255, blue: 247 / 255)

    /// Seçili temanın eşya renkleri (16.12)
    static var kitSuitcase: Color { Color(hex: ThemeStore.shared.kit.suitcase) }
    static var kitBox: Color { Color(hex: ThemeStore.shared.kit.box) }
    static var kitBag: Color { Color(hex: ThemeStore.shared.kit.bag) }
    static var kitSoft: Color { Color(hex: ThemeStore.shared.kit.soft) }
    static var kitSuitcaseUI: UIColor { UIColor(hex: ThemeStore.shared.kit.suitcase) }
    static var kitBoxUI: UIColor { UIColor(hex: ThemeStore.shared.kit.box) }
    static var kitBagUI: UIColor { UIColor(hex: ThemeStore.shared.kit.bag) }
    static var kitSoftUI: UIColor { UIColor(hex: ThemeStore.shared.kit.soft) }
    /// Uyarı (dikkat) rengi: temanın kendi turuncusu; hata hâlâ kırmızı
    static var warning: Color { let w = ThemeStore.shared.kit.warning; return dyn(w.light, w.dark) }
    static var warningUI: UIColor { UIColor(hex: ThemeStore.shared.kit.warningFill) }

    /// Seçili temanın açık/koyu renk çifti
    private static func t(_ k: KeyPath<ThemePalette, Pair>, alpha: CGFloat = 1) -> Color {
        let p = ThemeStore.shared.palette[keyPath: k]
        return dyn(p.light, p.dark, alpha: alpha)
    }

    /// Uyarlanır renk: açık / koyu mod
    private static func dyn(_ light: UInt32, _ dark: UInt32, alpha: CGFloat = 1) -> Color {
        func ui(_ h: UInt32) -> UIColor {
            UIColor(red: CGFloat((h >> 16) & 0xFF) / 255, green: CGFloat((h >> 8) & 0xFF) / 255,
                    blue: CGFloat(h & 0xFF) / 255, alpha: alpha)
        }
        return Color(UIColor { $0.userInterfaceStyle == .dark ? ui(dark) : ui(light) })
    }

    /// Ekran zemini (düz renk gereken yerler): açıkta açık mavi, koyuda açılış ekranındaki gibi lacivert-siyah
    static var background: Color { t(\.background) }
    /// Kartlar / liste satırları: açıkta buz mavisi (zeminden açık, yazı net okunur), koyuda lacivert
    static var card: Color { t(\.card) }
    /// Alttaki sabit çubuklar (plan düğmesi vb.) için buzlu camın üstüne hafif marka tonu
    static var barTint: Color { t(\.bar, alpha: 0.75) }

    /// 3B bagaj sahnesinin arka planı: açıkta açık mavi, koyuda lacivert (başlık her iki modda okunur)
    static var sceneTop: Color { t(\.sceneTop) }
    static var sceneBottom: Color { t(\.sceneBottom) }
    static var sceneBackground: LinearGradient {
        LinearGradient(colors: [sceneTop, sceneBottom], startPoint: .top, endPoint: .bottom)
    }

    static let skyUI = UIColor(red: 98 / 255, green: 155 / 255, blue: 240 / 255, alpha: 1)
    static let greenUI = UIColor(red: 95 / 255, green: 197 / 255, blue: 159 / 255, alpha: 1)
    static let lilacUI = UIColor(red: 156 / 255, green: 123 / 255, blue: 247 / 255, alpha: 1)
    static var accentUI: UIColor { UIColor(hex: ThemeStore.shared.palette.accent.light) }
}

/// Ekran zemini — düz renk, koyu moddaki gibi 3 renkli düzen (15.12):
///   açık:  zemin açık mavi #D2E0F5 · kart mavi-beyaz #E6EEFB · düğme su yeşili #36A27E
///   koyu:  zemin lacivert-siyah #030B26 · kart lacivert #0C1A45 · düğme su yeşili #36A27E
struct BrandBackground: View {
    var body: some View { Brand.background }
}

extension View {
    /// Alttaki sabit çubuk zemini: buzlu cam + hafif marka tonu (bembeyaz olmasın)
    func brandBar() -> some View {
        background { ZStack { Rectangle().fill(.bar); Brand.barTint }.ignoresSafeArea(edges: .bottom) }
    }

    /// Liste/form ekranlarına marka zeminini uygular (14.12)
    func brandListBackground() -> some View {
        scrollContentBackground(.hidden)
            .background(BrandBackground().ignoresSafeArea())
    }

    /// Form ekranlarında klavyeyi kapatma: kaydırınca kapanır, klavyenin
    /// üstünde "Bitti" düğmesi olur (rakam klavyesinde Return tuşu yok).
    func klavyeKapatilabilir() -> some View {
        scrollDismissesKeyboard(.immediately)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Bitti") {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                                        to: nil, from: nil, for: nil)
                    }
                    .fontWeight(.semibold)
                }
            }
    }
}

extension Locale {
    /// Ekranda ondalık virgül (18,0 kg; 54,9 cm) için
    static let tr = Locale(identifier: "tr_TR")
}
