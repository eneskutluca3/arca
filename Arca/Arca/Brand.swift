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
    /// Logodaki bavul ve kolinin yeşili (#5FC59F; 14.12'de turuncudan değiştirildi) ve beyaz yazının
    /// okunduğu tonu (#36A27E; kalın yazıda kontrast 3,2:1) — ana eylem düğmesi
    static let green = Color(red: 95 / 255, green: 197 / 255, blue: 159 / 255)
    static let greenDeep = Color(red: 54 / 255, green: 162 / 255, blue: 126 / 255)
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
    static let background = dyn(0xDAE7FA, 0x030B26)
    /// Kartlar / liste satırları: açıkta buz mavisi (zeminden açık, yazı net okunur), koyuda lacivert
    static let card = dyn(0xF0F6FF, 0x0C1A45)
    /// Alttaki sabit çubuklar (plan düğmesi vb.) için buzlu camın üstüne hafif marka tonu
    static let barTint = dyn(0xD3E3FA, 0x0A1638, alpha: 0.55)

    static let skyUI = UIColor(red: 98 / 255, green: 155 / 255, blue: 240 / 255, alpha: 1)
    static let greenUI = UIColor(red: 95 / 255, green: 197 / 255, blue: 159 / 255, alpha: 1)
    static let accentUI = UIColor(red: 43 / 255, green: 103 / 255, blue: 219 / 255, alpha: 1)
}

/// Ekran zemini: açık modda yukarıda açık mavi, aşağıda açık su yeşili yumuşak geçiş (bembeyaz değil);
/// koyu modda düz lacivert-siyah (15.12)
struct BrandBackground: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        if scheme == .dark {
            Color(red: 3 / 255, green: 11 / 255, blue: 38 / 255)
        } else {
            LinearGradient(colors: [Color(red: 208 / 255, green: 225 / 255, blue: 251 / 255),   // açık mavi
                                    Color(red: 218 / 255, green: 233 / 255, blue: 250 / 255),
                                    Color(red: 207 / 255, green: 238 / 255, blue: 226 / 255)],  // açık su yeşili
                           startPoint: .top, endPoint: .bottom)
        }
    }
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
