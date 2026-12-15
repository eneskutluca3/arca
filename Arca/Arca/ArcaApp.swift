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
    init() {
        // İmza dokunuş (15.12): büyük başlıklar SF Pro Rounded — logodaki yuvarlak eşyalarla uyumlu; gövde metni aynı
        let base = UIFont.systemFont(ofSize: 34, weight: .bold)
        if let d = base.fontDescriptor.withDesign(.rounded) {
            UINavigationBar.appearance().largeTitleTextAttributes = [.font: UIFont(descriptor: d, size: 34)]
        }
    }

    @State private var showSplash = true
    @State private var reveal: CGFloat = 0          // 0: açılış ekranı tam, 1: ana ekran tamamen açıldı
    @AppStorage(AppTheme.storageKey) private var theme = AppTheme.arca.rawValue                 // 16.12 tema
    @AppStorage(AppearanceMode.storageKey) private var appearance = AppearanceMode.system.rawValue

    var body: some View {
        themedStack
            .preferredColorScheme((AppearanceMode(rawValue: appearance) ?? .system).colorScheme)
    }

    private var themedStack: some View {
        ZStack {
            // Ana ekran arkada hazır bekler; açılırken çok hafifçe büyüyerek yerine oturur
            ContentView()
                .tint(Brand.accent)
                .id(theme)                                    // tema değişince renkler baştan kurulur
                .scaleEffect(0.97 + 0.03 * reveal)
            if showSplash {
                // Geçiş (15.12): Instagram / WhatsApp tarzı — açılış ekranı hızlıca solar, hafifçe büyür;
                // ana ekran altından belirir. Kısa ve sade; dikkat içerikte kalır.
                SplashView { openApp() }
                    .scaleEffect(1 + 0.04 * reveal)
                    .opacity(1 - reveal)
                    .zIndex(1)
            }
        }
    }

    private func openApp() {
        withAnimation(.easeOut(duration: 0.4)) { reveal = 1 }
        // animasyon bitince açılış ekranını hiyerarşiden kaldır
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { showSplash = false }
        }
    }
}
