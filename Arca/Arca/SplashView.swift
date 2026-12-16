//
//  SplashView.swift
//  Arca
//
//  Açılış animasyonu (14.12, Enes'in son tasarımı: docs/logo/splash_tasarim.png). Toplam ~3,8 s;
//  dokunarak geçilemez. Kamera, araba ve eşyalar sabit; kapak açılmaz.
//    0,0–0,6 s  lacivert (#071B55) zemin belirir, ortadan yumuşak mavi ışık yayılır, köşe desenleri gelir
//    0,6–1,3 s  ARCA yazısı kalemle çiziliyormuş gibi ortaya çıkar, sonda hafifçe parlar
//    1,3–2,5 s  açık bagajlı araba %96'dan %100'e, hafifçe yukarı kayarak belirir ve oturur
//    2,5–3,5 s  stop lambaları yanar, arabanın arkasında ve altında hafif mavi ışık, eşyalarda hafif parlama
//    3,5–3,8 s  kısa bekleme, ardından ana ekrana çemberle geçiş (ArcaApp.swift). Yükleme halkası
//               kaldırıldı: arkada gerçekten bir şey yüklenmiyor.
//  Araç görseli: SplashAcik (1800 px; ortadaki 1024 px asıl çizim, çevresi zeminin yumuşatılmış devamı).
//  "Hareketi azalt" açıksa yalnızca kısa bir solma yapılır.
//

import SwiftUI
import CoreHaptics

/// ARCA yazısının çizgilerinin orta hattı (docs/logo/arca_yazi.png). Yazı resimden gelir; bu yol yalnızca
/// yazının kalemle çiziliyormuş gibi ortaya çıkması için maske olarak kullanılır. Noktalar resmin
/// genişliğine göre normalleştirildi (0–1).
struct ArcaWordmarkPath: Shape {
    static let strokes: [[CGPoint]] = [
        [CGPoint(x: 0.0193, y: 0.2328), CGPoint(x: 0.1401, y: 0.0289), CGPoint(x: 0.2580, y: 0.2328)],
        [CGPoint(x: 0.3010, y: 0.2328), CGPoint(x: 0.3010, y: 0.1416)],
        [CGPoint(x: 0.2898, y: 0.0178), CGPoint(x: 0.4655, y: 0.0801), CGPoint(x: 0.3010, y: 0.1357),
         CGPoint(x: 0.4878, y: 0.2231)],
        [CGPoint(x: 0.7116, y: 0.0215), CGPoint(x: 0.5360, y: 0.1275), CGPoint(x: 0.7087, y: 0.2268)],
        [CGPoint(x: 0.7420, y: 0.2328), CGPoint(x: 0.8592, y: 0.0289), CGPoint(x: 0.9807, y: 0.2328)],
    ]
    static let aspect: CGFloat = 0.2446          // resmin yüksekliği / genişliği

    func path(in rect: CGRect) -> Path {
        let s = rect.width
        var p = Path()
        for stroke in Self.strokes {
            guard let first = stroke.first else { continue }
            p.move(to: CGPoint(x: rect.minX + first.x * s, y: rect.minY + first.y * s))
            for pt in stroke.dropFirst() {
                p.addLine(to: CGPoint(x: rect.minX + pt.x * s, y: rect.minY + pt.y * s))
            }
        }
        return p
    }
}

struct SplashView: View {
    var onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Aşamalar
    @State private var bgIn = false
    @State private var glowIn = false
    @State private var cornersIn = false
    @State private var draw: CGFloat = 0
    @State private var logoBright = false
    @State private var carIn = false
    @State private var lightsOn = false
    @State private var finished = false

    // Renkler (tasarım görselinden ölçüldü)
    // 16.12: yeni logoya göre gece laciverti ailesi (eski kral mavisi #071B55… aynı dönüşümle sadeleştirildi)
    // 16.12: açılış ekranı her zaman gece laciverti (açık sürüm denendi, beğenilmedi; renkler yerinde duruyor)
    private var isDark: Bool { true }
    private func c(_ hex: UInt32) -> Color { Color(hex: hex) }
    private var navy: Color { isDark ? c(0x101B30) : c(0xE9EDF5) }
    private var navyDeep: Color { isDark ? c(0x0E182D) : c(0xE1E6EF) }   // köşeler
    private var navyMid: Color { isDark ? c(0x121F3A) : c(0xE9EDF5) }    // orta (araç görselinin zemini)
    private var ambient: Color { isDark ? c(0x273E6F) : c(0xFFFFFF) }    // ortadaki ışık
    private var band: Color { isDark ? c(0x162646) : c(0xDCE2EC) }       // köşe desenleri
    private var wordmark: Color { isDark ? .white : c(0x13213F) }
    private let orange = Color(red: 1.0, green: 0.42, blue: 0.08)

    var body: some View {
        GeometryReader { geo in
            let W = geo.size.width, H = geo.size.height
            // tasarım 9:16'lık (941×1672) bir kare üzerinde; daha uzun ekranlarda ortalanır
            let boxH = min(H, W * 1672 / 941)
            let top = (H - boxH) / 2
            let logoW = W * 0.593
            let carW = W * 0.913

            ZStack {
                // düz lacivert zemin ilk kareden itibaren tam opak: arkadaki ana ekran bir an bile görünmez
                // (açılış [launch] ekranıyla aynı renk, geçiş fark edilmez) (16.12)
                navyMid
                background(size: geo.size)
                car(width: carW)
                    .position(x: W / 2, y: top + boxH * 0.514)
                logo(width: logoW)
                    .position(x: W / 2, y: top + boxH * 0.217)
            }
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Arca, bagaj yükleme asistanı yükleniyor")
        .task { await run() }
    }

    // MARK: - Katmanlar

    @ViewBuilder private func background(size: CGSize) -> some View {
        let W = size.width, H = size.height
        ZStack {
            LinearGradient(stops: [.init(color: navyDeep, location: 0),
                                   .init(color: navyMid, location: 0.5),
                                   .init(color: navyDeep, location: 1)],
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [ambient.opacity(0.45), ambient.opacity(0)],
                           center: UnitPoint(x: 0.5, y: 0.55), startRadius: 0,
                           endRadius: W * (glowIn ? 0.75 : 0.25))
                .opacity(glowIn ? 1 : 0)
            corners(W: W, H: H)
        }
        .background(navy)
        .opacity(bgIn ? 1 : 0)
    }

    /// Köşelerde tasarımdaki kalın, yumuşakça kaybolan kırık çizgiler (sağ üstte "<", sol altta ">")
    @ViewBuilder private func corners(W: CGFloat, H: CGFloat) -> some View {
        let style = StrokeStyle(lineWidth: W * 0.055, lineCap: .butt, lineJoin: .miter)
        ZStack {
            Path { p in
                p.move(to: CGPoint(x: W * 1.09, y: -W * 0.18))
                p.addLine(to: CGPoint(x: W * 0.84, y: W * 0.143))
                p.addLine(to: CGPoint(x: W * 1.09, y: W * 0.463))
            }
            .stroke(LinearGradient(stops: [.init(color: band, location: 0),
                                           .init(color: band, location: 0.143 / 0.30),
                                           .init(color: band.opacity(0), location: 1)],
                                   startPoint: UnitPoint(x: 0.5, y: 0),
                                   endPoint: UnitPoint(x: 0.5, y: W * 0.30 / H)), style: style)
            Path { p in
                p.move(to: CGPoint(x: -W * 0.113, y: H - W * 0.444))
                p.addLine(to: CGPoint(x: W * 0.137, y: H - W * 0.124))
                p.addLine(to: CGPoint(x: -W * 0.113, y: H + W * 0.196))
            }
            .stroke(LinearGradient(stops: [.init(color: band.opacity(0), location: 0),
                                           .init(color: band, location: 0.10 / 0.25),
                                           .init(color: band, location: 1)],
                                   startPoint: UnitPoint(x: 0.5, y: 1 - W * 0.25 / H),
                                   endPoint: UnitPoint(x: 0.5, y: 1)), style: style)
        }
        .opacity(cornersIn ? 1 : 0)
    }

    @ViewBuilder private func logo(width w: CGFloat) -> some View {
        Image("ArcaYazi")
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .foregroundStyle(wordmark)
            .frame(width: w, height: w * ArcaWordmarkPath.aspect)
            .mask {
                if draw < 1 {
                    ArcaWordmarkPath()
                        .trim(from: 0, to: draw)
                        .stroke(style: StrokeStyle(lineWidth: w * 0.05, lineCap: .round, lineJoin: .round))
                } else {
                    Rectangle()
                }
            }
            .opacity(logoBright ? 1 : 0.82)
            .shadow(color: .white.opacity(logoBright && isDark ? 0.18 : 0), radius: 6)
    }

    /// Araba görseli 1800 px karede: ortadaki 1024 px asıl çizim, çevresi zeminin yumuşatılmış devamı.
    /// Böylece görselin kenarı ekranda hiç görünmez; dışa doğru lacivert zemine karışır.
    private static let pad: CGFloat = 1800 / 1024
    private static func p(_ x: CGFloat) -> CGFloat { (388 + x * 1024) / 1800 }   // 1024 çerçeveden 1800 çerçeveye

    @ViewBuilder private func car(width w: CGFloat) -> some View {
        let S = w * Self.pad
        ZStack {
            // arkadaki hafif mavi ışık
            Ellipse()
                .fill(ambient.opacity(lightsOn ? 0.35 : 0))
                .frame(width: w * 0.95, height: w * 0.6)
                .blur(radius: w * 0.12)
            ZStack {
                Image("SplashAcik").resizable().scaledToFit()
                    // eşyalarda ve kaportada çok hafif parlama
                    .brightness(lightsOn ? 0.025 : 0)
                    .saturation(lightsOn ? 1.06 : 1)
                // stop lambalarının ışıması
                ForEach([CGPoint(x: Self.p(0.198), y: Self.p(0.566)), CGPoint(x: Self.p(0.797), y: Self.p(0.566))],
                        id: \.x) { pt in
                    Circle()
                        .fill(orange)
                        .frame(width: w * 0.15, height: w * 0.15)
                        .blur(radius: w * 0.045)
                        .opacity(lightsOn ? 0.6 : 0)
                        .position(x: pt.x * S, y: pt.y * S)
                        .blendMode(.screen)
                }
                // arabanın altındaki mavi yer ışığı
                Ellipse()
                    .fill(ambient.opacity(lightsOn ? 0.45 : 0))
                    .frame(width: w * 0.75, height: w * 0.12)
                    .blur(radius: w * 0.05)
                    .position(x: S / 2, y: Self.p(0.93) * S)
                    .blendMode(.screen)
            }
            .frame(width: S, height: S)
            // dışa doğru zemine karışsın
            .mask(RadialGradient(gradient: Gradient(stops: [.init(color: .black, location: 0),
                                                            .init(color: .black, location: 0.6),
                                                            .init(color: .clear, location: 0.95)]),
                                 center: .center, startRadius: 0, endRadius: S / 2))
        }
        .scaleEffect(carIn ? 1 : 0.96)
        .offset(y: carIn ? 0 : w * 0.035)
        .opacity(carIn ? 1 : 0)
        .frame(width: w, height: w)          // yerleşim için asıl boyut; büyük görsel taşabilir
    }

    // MARK: - Zamanlama

    private func wait(_ s: Double) async { try? await Task.sleep(for: .milliseconds(Int(s * 1000))) }

    private func run() async {
        if reduceMotion {
            bgIn = true; glowIn = true; cornersIn = true; draw = 1; logoBright = true
            carIn = true; lightsOn = true
            await wait(1.0); finish(); return
        }
        // 16.12 gece: zemin artık ilk kareden dolu olduğu için başta boş lacivert beklenmez; yazı hemen
        // çizilmeye başlar, araba yazıyla üst üste biner. Toplam ~2,7 s.
        withAnimation(.easeOut(duration: 0.6)) { bgIn = true }
        withAnimation(.easeOut(duration: 0.9)) { glowIn = true }
        withAnimation(.easeOut(duration: 0.5)) { cornersIn = true }
        await wait(0.05)
        // 0,05–0,6 yazı
        withAnimation(.easeInOut(duration: 0.55)) { draw = 1 }
        await wait(0.35)
        // 0,4–1,4 araba (yazı bitmeden gelmeye başlar)
        withAnimation(.timingCurve(0.22, 1, 0.36, 1, duration: 1.0)) { carIn = true }
        await wait(0.2)
        withAnimation(.easeOut(duration: 0.3)) { logoBright = true }
        await wait(0.85)                                                   // 1,45 s
        // 1,45–2,25 ışıklar
        EngineStartHaptic.play()                 // stoplar yanarken motor çalışma titreşimi
        withAnimation(.easeInOut(duration: 0.8)) { lightsOn = true }
        await wait(0.8)
        await wait(0.45)                     // ~2,7 s; bu sırada ana ekran arkada kurulur (ArcaApp)
        finish()
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        onFinish()
    }
}

#Preview { SplashView(onFinish: {}) }

/// Stoplar yanarken motorun çalışmasını hissettiren titreşim (16.12 gece): marşın kısa tıkırtıları,
/// motorun "tutduğu" an güçlü bir vuruş, ardından sönümlenen rölanti titreşimi. Ses yok.
enum EngineStartHaptic {
    private static var engine: CHHapticEngine?

    static func play() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            let e = try CHHapticEngine()
            e.isAutoShutdownEnabled = true
            try e.start()
            engine = e
            var ev: [CHHapticEvent] = []
            func tap(_ t: Double, _ i: Float, _ s: Float) {
                ev.append(CHHapticEvent(eventType: .hapticTransient, parameters: [
                    .init(parameterID: .hapticIntensity, value: i), .init(parameterID: .hapticSharpness, value: s)],
                    relativeTime: t))
            }
            // marş: 4 hızlı, hafif tık
            for k in 0..<4 { tap(Double(k) * 0.075, 0.45, 0.6) }
            // motor tutar: güçlü vuruş
            tap(0.32, 1.0, 0.35)
            // rölanti: alçak, sönümlenen sürekli titreşim
            ev.append(CHHapticEvent(eventType: .hapticContinuous, parameters: [
                .init(parameterID: .hapticIntensity, value: 0.55), .init(parameterID: .hapticSharpness, value: 0.08)],
                relativeTime: 0.34, duration: 0.7))
            let fade = CHHapticParameterCurve(parameterID: .hapticIntensityControl, controlPoints: [
                .init(relativeTime: 0.34, value: 1.0), .init(relativeTime: 0.6, value: 0.6),
                .init(relativeTime: 1.04, value: 0.0)], relativeTime: 0)
            let p = try CHHapticPattern(events: ev, parameterCurves: [fade])
            try e.makePlayer(with: p).start(atTime: 0)
        } catch {
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        }
    }
}
