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
    @State private var appReady = false

    var body: some Scene {
        WindowGroup {
            ZStack {
                // Ana ekran arkada hazır bekler; açılış bitince hafifçe büyüyüp netleşerek gelir (14.12)
                ContentView()
                    .scaleEffect(appReady ? 1 : 0.94)
                    .opacity(appReady ? 1 : 0)
                    .blur(radius: appReady ? 0 : 10)
                if showSplash {
                    SplashView {
                        withAnimation(.spring(response: 0.65, dampingFraction: 0.88)) {
                            appReady = true
                            showSplash = false
                        }
                    }
                    // Açılış ekranı kullanıcıya doğru büyüyüp solarak çekilir ("içinden geçiyormuş" hissi)
                    .transition(.asymmetric(insertion: .identity,
                                            removal: .opacity.combined(with: .scale(scale: 1.12))))
                    .zIndex(1)
                }
            }
        }
    }
}
