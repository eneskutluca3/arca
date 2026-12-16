//
//  ArcaApp.swift
//  Arca
//
//  Created by Enes Kutluca on 9.11.2026.
//

import SwiftUI

@main
struct ArcaApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

/// 16.12 gece: açılış ekranı her zaman koyu. Pencere sahnesi daha ilk kare çizilmeden koyuya ayarlanır;
/// yoksa açılışta üstteki saat bir an siyah olup sonra beyaza dönüyordu. Kullanıcının görünüm seçimi
/// (Açık / Koyu / Telefona göre) açılış bitince uygulanır (RootView.openApp).
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let c = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        c.delegateClass = SplashSceneDelegate.self
        return c
    }
}

final class SplashSceneDelegate: NSObject, UIWindowSceneDelegate {
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        (scene as? UIWindowScene)?.traitOverrides.userInterfaceStyle = .dark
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
    /// Ana ekran açılış animasyonu başladıktan sonra kurulur (16.12 gece): ilk karede ana ekranın
    /// (eşya listesi, araç verisi, 3B hazırlığı) kurulması açılışı geciktiriyordu
    @State private var mainReady = false
    @State private var reveal: CGFloat = 0          // 0: açılış ekranı tam, 1: ana ekran tamamen açıldı
    @AppStorage(AppearanceMode.storageKey) private var appearance = AppearanceMode.system.rawValue

    var body: some View {
        themedStack
            .onChange(of: appearance) { _, new in AppearanceMode.apply(rawValue: new) }
    }

    private var themedStack: some View {
        ZStack {
            // Ana ekran arkada hazır bekler; açılırken çok hafifçe büyüyerek yerine oturur
            if mainReady {
                ContentView()
                    .tint(Brand.accent)                       // tema renkleri gözlemlenir, değişince anında yenilenir
                    .scaleEffect(0.97 + 0.03 * reveal)
            }
            if showSplash {
                // Geçiş (15.12): Instagram / WhatsApp tarzı — açılış ekranı hızlıca solar, hafifçe büyür;
                // ana ekran altından belirir. Kısa ve sade; dikkat içerikte kalır.
                SplashView { openApp() }
                    .task {
                        // ana ekran, açılış animasyonu durduktan sonra (stoplar yandıktan sonraki kısa
                        // bekleme) kurulur: animasyon sırasında kurulunca açılış takılıyordu
                        try? await Task.sleep(for: .milliseconds(2280))
                        mainReady = true
                    }
                    .scaleEffect(1 + 0.04 * reveal)
                    .opacity(1 - reveal)
                    .zIndex(1)
            }
        }
    }

    private func openApp() {
        mainReady = true
        // açılış bitti: sahnedeki geçici "koyu" kaldırılır, kullanıcının görünüm seçimi uygulanır
        for scene in UIApplication.shared.connectedScenes {
            (scene as? UIWindowScene)?.traitOverrides.remove(UITraitUserInterfaceStyle.self)
        }
        AppearanceMode.apply(rawValue: appearance, animated: false)
        withAnimation(.easeOut(duration: 0.4)) { reveal = 1 }
        // animasyon bitince açılış ekranını hiyerarşiden kaldır
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { showSplash = false }
        }
    }
}
