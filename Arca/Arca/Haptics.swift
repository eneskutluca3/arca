//
//  Haptics.swift
//  Arca
//
//  Uygulama içi titreşimler (16.12 gece): az ve anlamlı yerlerde. Ses yok.
//    nokta        ölçümde her köşe noktası yerleşince hafif tık
//    tamam        ölçüm tamamlandı / plan hazır (başarı)
//    uyarı        planda sığmayan eşya var (iki vuruşlu uyarı, başarıyla karışmaz)
//

import UIKit

enum Haptics {
    static func point() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func warning() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
}
