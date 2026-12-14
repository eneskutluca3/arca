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
    private static func dyn(_ light: UInt32, _ dark: UInt32) -> Color {
        func ui(_ h: UInt32) -> UIColor {
            UIColor(red: CGFloat((h >> 16) & 0xFF) / 255, green: CGFloat((h >> 8) & 0xFF) / 255,
                    blue: CGFloat(h & 0xFF) / 255, alpha: 1)
        }
        return Color(UIColor { $0.userInterfaceStyle == .dark ? ui(dark) : ui(light) })
    }

    /// Ekran zemini: açıkta hafif mavimsi gri, koyuda açılış ekranındaki gibi lacivert-siyah
    static let background = dyn(0xEEF2FA, 0x030B26)
    /// Kartlar / liste satırları: açıkta beyaz, koyuda lacivert
    static let card = dyn(0xFFFFFF, 0x0C1A45)

    static let skyUI = UIColor(red: 98 / 255, green: 155 / 255, blue: 240 / 255, alpha: 1)
    static let greenUI = UIColor(red: 95 / 255, green: 197 / 255, blue: 159 / 255, alpha: 1)
    static let accentUI = UIColor(red: 43 / 255, green: 103 / 255, blue: 219 / 255, alpha: 1)
}

extension View {
    /// Liste/form ekranlarına marka zeminini ve kart rengini uygular (14.12)
    func brandListBackground() -> some View {
        scrollContentBackground(.hidden)
            .background(Brand.background.ignoresSafeArea())
    }
}
