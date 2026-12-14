//
//  SplashView.swift
//  Arca
//
//  Açılış animasyonu (14.12, Enes'in son tasarımı: docs/logo/splash_tasarim.png). Toplam 5 s;
//  ekrana dokununca hemen geçilir. Kamera, araba ve eşyalar sabit; kapak açılmaz.
//    0,0–0,6 s  lacivert (#071B55) zemin belirir, ortadan yumuşak mavi ışık yayılır, köşe desenleri gelir
//    0,6–1,3 s  ARCA yazısı kalemle çiziliyormuş gibi ortaya çıkar, sonda hafifçe parlar
//    1,3–2,5 s  açık bagajlı araba %96'dan %100'e, hafifçe yukarı kayarak belirir ve oturur
//    2,5–3,5 s  stop lambaları yanar, arabanın arkasında ve altında hafif mavi ışık, eşyalarda hafif parlama
//    3,5–5,0 s  altta açık mavi–beyaz dönen yükleme halkası
//  Araç görseli: SplashAcik (1800 px; ortadaki 1024 px asıl çizim, çevresi zeminin yumuşatılmış devamı).
//  "Hareketi azalt" açıksa yalnızca kısa bir solma yapılır.
//

import SwiftUI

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
    @State private var loaderIn = false
    @State private var spin = false
    @State private var finished = false

    // Renkler (tasarım görselinden ölçüldü)
    private let navy = Color(red: 7 / 255, green: 27 / 255, blue: 85 / 255)           // #071B55
    private let navyDeep = Color(red: 0 / 255, green: 17 / 255, blue: 84 / 255)       // köşeler
    private let navyMid = Color(red: 1 / 255, green: 26 / 255, blue: 108 / 255)       // orta
    private let ambient = Color(red: 20 / 255, green: 72 / 255, blue: 190 / 255)      // ortadaki mavi ışık
    private let band = Color(red: 2 / 255, green: 36 / 255, blue: 130 / 255)          // köşe desenleri
    private let lightBlue = Color(red: 0.55, green: 0.74, blue: 1.0)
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
                background(size: geo.size)
                car(width: carW)
                    .position(x: W / 2, y: top + boxH * 0.514)
                logo(width: logoW)
                    .position(x: W / 2, y: top + boxH * 0.217)
                loader(size: W * 0.095)
                    .position(x: W / 2, y: top + boxH * 0.794)
            }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture { finish() }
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
            .foregroundStyle(.white)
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
            .shadow(color: .white.opacity(logoBright ? 0.18 : 0), radius: 6)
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

    private func loader(size d: CGFloat) -> some View {
        ZStack {
            Circle()
                .stroke(lightBlue.opacity(0.12), lineWidth: max(2.5, d * 0.085))
            Circle()
                .trim(from: 0, to: 0.75)
                .stroke(AngularGradient(colors: [lightBlue.opacity(0), lightBlue, .white],
                                        center: .center, startAngle: .degrees(0), endAngle: .degrees(270)),
                        style: StrokeStyle(lineWidth: max(2.5, d * 0.085), lineCap: .round))
                .rotationEffect(.degrees(spin ? 360 : 0))    // saat yönünde
        }
        .frame(width: d, height: d)
        .opacity(loaderIn ? 1 : 0)
    }

    // MARK: - Zamanlama

    private func wait(_ s: Double) async { try? await Task.sleep(for: .milliseconds(Int(s * 1000))) }

    private func run() async {
        if reduceMotion {
            bgIn = true; glowIn = true; cornersIn = true; draw = 1; logoBright = true
            carIn = true; lightsOn = true; loaderIn = true
            await wait(1.0); finish(); return
        }
        // 0,0–0,6 zemin
        withAnimation(.easeOut(duration: 0.6)) { bgIn = true }
        withAnimation(.easeOut(duration: 0.9)) { glowIn = true }
        withAnimation(.easeOut(duration: 0.6).delay(0.15)) { cornersIn = true }
        await wait(0.6)
        // 0,6–1,3 yazı
        withAnimation(.easeInOut(duration: 0.55)) { draw = 1 }
        await wait(0.55)
        withAnimation(.easeOut(duration: 0.3)) { logoBright = true }
        await wait(0.15)                                                   // 1,3 s
        // 1,3–2,5 araba
        withAnimation(.timingCurve(0.22, 1, 0.36, 1, duration: 1.2)) { carIn = true }
        await wait(1.2)                                                    // 2,5 s
        // 2,5–3,5 ışıklar
        withAnimation(.easeInOut(duration: 1.0)) { lightsOn = true }
        await wait(1.0)                                                    // 3,5 s
        // 3,5–5,0 yükleme halkası
        withAnimation(.easeOut(duration: 0.3)) { loaderIn = true }
        withAnimation(.linear(duration: 1.0).repeatForever(autoreverses: false)) { spin = true }
        await wait(1.5)                                                    // 5,0 s
        finish()
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        onFinish()
    }
}

#Preview { SplashView(onFinish: {}) }
