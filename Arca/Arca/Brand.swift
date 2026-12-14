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
    static let greenDeep = dyn(0x5FC59F, 0x36A27E)
    /// Ana eylem düğmesinin yazı rengi: açık modda lacivert (açık yeşilde net okunur), koyu modda beyaz
    static let onAction = dyn(0x0B1A45, 0xFFFFFF)
    /// "Tamam / sığdı / hazır" anlamındaki yazı ve işaretler: açıkta koyu (okunur), koyuda logodaki yeşil
    static let success = dyn(0x1F8A66, 0x5FC59F)
    /// Sırt/spor çantası: yeşil bavullarla karışmasın diye lila
    static let lilac = Color(red: 156 / 255, green: 123 / 255, blue: 247 / 255)

    /// Uyarlanır renk: açık / koyu mod
    private static func dyn(_ light: UInt32, _ dark: UInt32, alpha: CGFloat = 1) -> Color {
        func ui(_ h: UInt32) -> UIColor {
            UIColor(red: CGFloat((h >> 16) & 0xFF) / 255, green: CGFloat((h >> 8) & 0xFF) / 255,
                    blue: CGFloat(h & 0xFF) / 255, alpha: alpha)
        }
        return Color(UIColor { $0.userInterfaceStyle == .dark ? ui(dark) : ui(light) })
    }

    /// Ekran zemini (düz renk gereken yerler): açıkta açık mavi, koyuda açılış ekranındaki gibi lacivert-siyah
    static let background = dyn(0xD2E0F5, 0x030B26)
    /// Kartlar / liste satırları: açıkta buz mavisi (zeminden açık, yazı net okunur), koyuda lacivert
    static let card = dyn(0xE6EEFB, 0x0C1A45)
    /// Alttaki sabit çubuklar (plan düğmesi vb.) için buzlu camın üstüne hafif marka tonu
    static let barTint = dyn(0xD2E0F5, 0x0A1638, alpha: 0.75)

    /// 3B bagaj sahnesinin arka planı: açıkta açık mavi, koyuda lacivert (başlık her iki modda okunur)
    static let sceneTop = dyn(0xEAF1FC, 0x13245A)
    static let sceneBottom = dyn(0xC8D8F1, 0x050E2E)
    static var sceneBackground: LinearGradient {
        LinearGradient(colors: [sceneTop, sceneBottom], startPoint: .top, endPoint: .bottom)
    }

    static let skyUI = UIColor(red: 98 / 255, green: 155 / 255, blue: 240 / 255, alpha: 1)
    static let greenUI = UIColor(red: 95 / 255, green: 197 / 255, blue: 159 / 255, alpha: 1)
    static let lilacUI = UIColor(red: 156 / 255, green: 123 / 255, blue: 247 / 255, alpha: 1)
    static let accentUI = UIColor(red: 43 / 255, green: 103 / 255, blue: 219 / 255, alpha: 1)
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
}

extension Locale {
    /// Ekranda ondalık virgül (18,0 kg; 54,9 cm) için
    static let tr = Locale(identifier: "tr_TR")
}
