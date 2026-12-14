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
    /// Logodaki bavulun turuncusu (#FD8001) ve beyaz yazının okunduğu koyu tonu (#E35F00) — ana eylem düğmesi
    static let orange = Color(red: 253 / 255, green: 128 / 255, blue: 1 / 255)
    static let orangeDeep = Color(red: 227 / 255, green: 95 / 255, blue: 0 / 255)

    static let skyUI = UIColor(red: 98 / 255, green: 155 / 255, blue: 240 / 255, alpha: 1)
    static let orangeUI = UIColor(red: 253 / 255, green: 128 / 255, blue: 1 / 255, alpha: 1)
    static let accentUI = UIColor(red: 43 / 255, green: 103 / 255, blue: 219 / 255, alpha: 1)
}
