//
//  ArcaApp.swift
//  Arca
//
//  Created by Enes Kutluca on 9.11.2026.
//

import SwiftUI

@main
struct ArcaApp: App {
    @State private var showSplash = true
    @State private var reveal: CGFloat = 0          // 0: açılış ekranı tam, 1: ana ekran tamamen açıldı

    var body: some Scene {
        WindowGroup {
            GeometryReader { geo in
                // ekranın köşelerine kadar ulaşan çember çapı (yumuşak kenar payıyla)
                let diag = hypot(geo.size.width, geo.size.height) * 1.25
                ZStack {
                    // Ana ekran arkada hazır bekler; açılırken hafifçe yaklaşıp netleşir
                    ContentView()
                        .scaleEffect(1.06 - 0.06 * reveal)
                        .blur(radius: 8 * (1 - reveal))
                    if showSplash {
                        SplashView { openApp() }
                            // Geçiş (14.12): arabanın olduğu yerden açılan yumuşak kenarlı bir çember,
                            // açılış ekranını ortadan dışa doğru açarak ana ekranı ortaya çıkarır.
                            .mask {
                                ZStack {
                                    Rectangle()
                                    Circle()
                                        .frame(width: diag * reveal, height: diag * reveal)
                                        .blur(radius: 30)
                                        .position(x: geo.size.width / 2, y: geo.size.height * 0.52)
                                        .blendMode(.destinationOut)
                                }
                                .compositingGroup()
                            }
                            .scaleEffect(1 + 0.04 * reveal)
                            .ignoresSafeArea()
                            .zIndex(1)
                    }
                }
            }
        }
    }

    private func openApp() {
        withAnimation(.timingCurve(0.65, 0, 0.3, 1, duration: 1.0)) { reveal = 1 }
        // animasyon bitince açılış ekranını hiyerarşiden kaldır
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.05) {
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { showSplash = false }
        }
    }
}
