//
//  ArcaApp.swift
//  Arca
//
//  Created by Enes Kutluca on 9.11.2026.
//

import SwiftUI

@main
struct ArcaApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

/// Açılış ekranı + ana ekran. Durum App yerine burada tutulur: App içindeki @State değişimleri
/// animasyonla uygulanmıyor, geçiş "çat" diye oluyordu (14.12).
struct RootView: View {
    @State private var showSplash = true
    @State private var reveal: CGFloat = 0          // 0: açılış ekranı tam, 1: ana ekran tamamen açıldı

    var body: some View {
        GeometryReader { geo in
            // ekranın köşelerine kadar ulaşan çember çapı (yumuşak kenar payıyla)
            let diag = hypot(geo.size.width, geo.size.height) * 1.3
            ZStack {
                // Ana ekran arkada hazır bekler; açılırken hafifçe yaklaşıp netleşir
                ContentView()
                    .scaleEffect(1.06 - 0.06 * reveal)
                    .blur(radius: 8 * (1 - reveal))
                    .opacity(0.4 + 0.6 * reveal)
                if showSplash {
                    // Geçiş: arabanın olduğu yerden açılan yumuşak kenarlı bir çember, açılış ekranını
                    // ortadan dışa doğru açarak ana ekranı ortaya çıkarır; açılış ekranı da hafifçe büyüyüp solar.
                    SplashView { openApp() }
                        .mask {
                            ZStack {
                                Rectangle()
                                Circle()
                                    .frame(width: diag * reveal, height: diag * reveal)
                                    .blur(radius: 40)
                                    .position(x: geo.size.width / 2, y: geo.size.height * 0.5)
                                    .blendMode(.destinationOut)
                            }
                            .compositingGroup()
                            .ignoresSafeArea()
                        }
                        .scaleEffect(1 + 0.05 * reveal)
                        .opacity(1 - 0.5 * reveal * reveal)
                        .zIndex(1)
                }
            }
        }
    }

    private func openApp() {
        withAnimation(.easeInOut(duration: 1.1)) { reveal = 1 }
        // animasyon bitince açılış ekranını hiyerarşiden kaldır
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(1150))
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { showSplash = false }
        }
    }
}
