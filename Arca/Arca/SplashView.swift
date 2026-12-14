//
//  SplashView.swift
//  Arca
//
//  Açılış animasyonu (14.12, Enes'in storyboard'u). Toplam ~5 s; ekrana dokununca hemen geçilir.
//    0,0–0,6 s  lacivert zemin, merkezden yayılan mavi ışık, köşelerde logodan esinli çizgiler
//    0,6–1,2 s  ARCA yazısı kalemle çiziliyormuş gibi ortaya çıkar
//    1,2–2,0 s  bagajı KAPALI araba belirir, stop lambaları yanar
//    2,0–2,8 s  bagaj kapağı menteşesi etrafında yukarı döner; içerideki eşyalar (yerinde, hareketsiz) görünür
//    2,8–3,6 s  açık bagaj oturur, arkada hafif ışık halesi, üstünden bir kez yumuşak yansıma geçer
//    3,6–5,0 s  altta açık mavi–beyaz dönen yükleme halkası
//  Görseller aynı 1800 px çerçevede hizalı: KapaliAraba, KapaliKapak, AcikGovde (kapaksız), AcikKapak.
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

/// Köşelerdeki logodan esinli ince çizgi: bir "^" ya da "<" kırığı
private struct Chevron: Shape {
    var points: [CGPoint]          // 0–1, kendi çerçevesine göre
    func path(in rect: CGRect) -> Path {
        var p = Path()
        guard let f = points.first else { return p }
        p.move(to: CGPoint(x: rect.minX + f.x * rect.width, y: rect.minY + f.y * rect.height))
        for pt in points.dropFirst() {
            p.addLine(to: CGPoint(x: rect.minX + pt.x * rect.width, y: rect.minY + pt.y * rect.height))
        }
        return p
    }
}

struct SplashView: View {
    var onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Aşamalar
    @State private var bgIn = false
    @State private var cornersIn = false
    @State private var draw: CGFloat = 0
    @State private var logoSolid = false
    @State private var carIn = false
    @State private var lightsOn = false
    @State private var hatchAngle: Double = 0     // kapalı kapağın dönüşü (derece): 0 → 90 (bize doğru, yukarı)
    @State private var openAngle: Double = -90    // açık kapağın dönüşü: -90 (yatay) → 0 (tavanın üstünde)
    @State private var closedGone = false         // kapalı araba yerini açık gövdeye bıraktı
    @State private var shine: CGFloat = -1      // yansıma bandının konumu (-1 → 1)
    @State private var halo = false
    @State private var loaderIn = false
    @State private var spin = false
    @State private var finished = false

    private let navy = Color(red: 2 / 255, green: 18 / 255, blue: 72 / 255)          // görsellerin zeminine yakın
    private let navyDeep = Color(red: 1 / 255, green: 10 / 255, blue: 44 / 255)
    private let lightBlue = Color(red: 0.55, green: 0.74, blue: 1.0)
    private let orange = Color(red: 1.0, green: 0.48, blue: 0.12)

    var body: some View {
        GeometryReader { geo in
            let W = geo.size.width
            let logoW = min(W * 0.58, 300)
            let carW = min(W * 0.86, 440)

            ZStack {
                background(size: geo.size)

                VStack(spacing: 0) {
                    Spacer(minLength: 0).frame(maxHeight: geo.size.height * 0.12)
                    logo(width: logoW)
                    Spacer(minLength: 0).frame(maxHeight: geo.size.height * 0.05)
                    car(width: carW)
                    loader
                        .padding(.top, 8)
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity)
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
        ZStack {
            LinearGradient(colors: [navyDeep, navy, navy, navyDeep], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [lightBlue.opacity(0.32), .clear], center: .center,
                           startRadius: 0, endRadius: max(size.width, size.height) * (bgIn ? 0.62 : 0.2))
            corners(size: size)
        }
        .opacity(bgIn ? 1 : 0)
    }

    @ViewBuilder private func corners(size: CGSize) -> some View {
        let s = min(size.width, size.height) * 0.34
        let style = StrokeStyle(lineWidth: 1.5, lineCap: .butt, lineJoin: .miter)
        ZStack {
            Chevron(points: [CGPoint(x: 0, y: 0.75), CGPoint(x: 0.42, y: 0), CGPoint(x: 0.84, y: 0.75)])
                .stroke(.white.opacity(0.10), style: style)
                .frame(width: s, height: s * 0.55)
                .position(x: s * 0.42, y: s * 0.55)
                .offset(x: cornersIn ? 0 : -10, y: cornersIn ? 0 : -10)
            Chevron(points: [CGPoint(x: 1, y: 0), CGPoint(x: 0, y: 0.5), CGPoint(x: 1, y: 1)])
                .stroke(.white.opacity(0.08), style: style)
                .frame(width: s * 0.5, height: s * 0.7)
                .position(x: size.width - s * 0.22, y: s * 0.62)
                .offset(x: cornersIn ? 0 : 10, y: cornersIn ? 0 : -10)
            Chevron(points: [CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0.5), CGPoint(x: 0, y: 1)])
                .stroke(.white.opacity(0.08), style: style)
                .frame(width: s * 0.5, height: s * 0.7)
                .position(x: s * 0.22, y: size.height - s * 0.62)
                .offset(x: cornersIn ? 0 : -10, y: cornersIn ? 0 : 10)
            Chevron(points: [CGPoint(x: 0.16, y: 0.25), CGPoint(x: 0.58, y: 1), CGPoint(x: 1, y: 0.25)])
                .stroke(.white.opacity(0.10), style: style)
                .frame(width: s, height: s * 0.55)
                .position(x: size.width - s * 0.42, y: size.height - s * 0.55)
                .offset(x: cornersIn ? 0 : 10, y: cornersIn ? 0 : 10)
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
            .opacity(logoSolid ? 1 : 0.85)
    }

    /// Araba görselleri 1800 px karede: ortadaki 1024 px asıl çizim, çevresi zeminin yumuşatılmış devamı.
    /// Böylece görselin kenarı ekranda hiç görünmez; dışa doğru lacivert zemine karışır.
    private static let pad: CGFloat = 1800 / 1024
    private static func p(_ x: CGFloat) -> CGFloat { (388 + x * 1024) / 1800 }   // 1024 çerçeveden 1800 çerçeveye

    @ViewBuilder private func car(width w: CGFloat) -> some View {
        let S = w * Self.pad
        ZStack {
            // arkadaki ışık halesi
            Ellipse()
                .fill(lightBlue.opacity(halo ? 0.22 : 0))
                .frame(width: w * 0.9, height: w * 0.5)
                .blur(radius: 40)
                .offset(y: w * 0.08)

            ZStack {
                // açık gövde (kapaksız; eşyalar içeride, hareketsiz)
                Image("AcikGovde").resizable().scaledToFit()
                    .opacity(closedGone ? 1 : 0)
                // kapalı araba
                Image("KapaliAraba").resizable().scaledToFit()
                    .opacity(closedGone ? 0 : 1)
                // kapalı kapak: tavandaki menteşe etrafında bize doğru döner, 90°'de görünmez olur
                Image("KapaliKapak").resizable().scaledToFit()
                    .rotation3DEffect(.degrees(hatchAngle), axis: (x: 1, y: 0, z: 0),
                                      anchor: UnitPoint(x: 0.5, y: Self.p(0.3263)), perspective: 0.45)
                    .opacity(hatchAngle < 89 ? 1 : 0)
                // açık kapak: aynı menteşeden dönmeye devam edip tavanın üstüne kalkar ve hafifçe yaylanarak oturur
                Image("AcikKapak").resizable().scaledToFit()
                    .rotation3DEffect(.degrees(openAngle), axis: (x: 1, y: 0, z: 0),
                                      anchor: UnitPoint(x: 0.5, y: Self.p(0.328)), perspective: 0.45)
                    .opacity(openAngle > -89 ? 1 : 0)
                // stop lambalarının ışıması
                ForEach([CGPoint(x: Self.p(0.198), y: Self.p(0.562)), CGPoint(x: Self.p(0.797), y: Self.p(0.562))],
                        id: \.x) { pt in
                    Circle()
                        .fill(orange)
                        .frame(width: w * 0.16, height: w * 0.16)
                        .blur(radius: w * 0.05)
                        .opacity(lightsOn ? 0.55 : 0)
                        .position(x: pt.x * S, y: pt.y * S)
                        .blendMode(.screen)
                }
                // bir kez geçen yumuşak ışık yansıması (yalnız arabanın üstünde)
                LinearGradient(colors: [.clear, .white.opacity(0.16), .clear],
                               startPoint: .leading, endPoint: .trailing)
                    .frame(width: w * 0.3, height: w * 0.8)
                    .rotationEffect(.degrees(20))
                    .offset(x: shine * w * 0.6)
                    .blendMode(.screen)
            }
            .frame(width: S, height: S)
            // dışa doğru zemine karışsın
            .mask(RadialGradient(gradient: Gradient(stops: [.init(color: .black, location: 0),
                                                            .init(color: .black, location: 0.6),
                                                            .init(color: .clear, location: 1)]),
                                 center: .center, startRadius: 0, endRadius: S / 2))
            .scaleEffect(carIn ? 1 : 0.96)
            .offset(y: carIn ? 0 : 14)
            .opacity(carIn ? 1 : 0)
        }
        .frame(width: w, height: w)          // yerleşim için asıl boyut; büyük görsel taşabilir
    }

    private var loader: some View {
        Circle()
            .trim(from: 0, to: 0.72)
            .stroke(AngularGradient(colors: [lightBlue.opacity(0), lightBlue, .white], center: .center),
                    style: StrokeStyle(lineWidth: 3, lineCap: .round))
            .frame(width: 28, height: 28)
            .rotationEffect(.degrees(spin ? 360 : 0))
            .opacity(loaderIn ? 1 : 0)
    }

    // MARK: - Zamanlama

    private func wait(_ s: Double) async { try? await Task.sleep(for: .milliseconds(Int(s * 1000))) }

    private func run() async {
        if reduceMotion {
            bgIn = true; cornersIn = true; draw = 1; logoSolid = true; carIn = true; lightsOn = true
            hatchAngle = 90; openAngle = 0; closedGone = true; halo = true
            await wait(1.0); finish(); return
        }
        withAnimation(.easeOut(duration: 0.6)) { bgIn = true }
        withAnimation(.easeOut(duration: 0.8).delay(0.1)) { cornersIn = true }
        await wait(0.6)                                                    // 0,6 s
        withAnimation(.easeInOut(duration: 0.55)) { draw = 1 }
        await wait(0.5)
        withAnimation(.easeOut(duration: 0.25)) { logoSolid = true }
        await wait(0.1)                                                    // 1,2 s
        withAnimation(.spring(response: 0.8, dampingFraction: 0.9)) { carIn = true }
        withAnimation(.easeInOut(duration: 0.6).delay(0.3)) { lightsOn = true }
        await wait(0.8)                                                    // 2,0 s
        // kilit açılır: kapak bir an hafifçe aralanır
        withAnimation(.easeOut(duration: 0.14)) { hatchAngle = 6 }
        await wait(0.18)
        withAnimation(.easeInOut(duration: 0.1)) { hatchAngle = 4 }
        await wait(0.1)
        // kapak menteşe etrafında hızlanarak yükselir; arkasında bagajın içi görünür
        withAnimation(.easeIn(duration: 0.12)) { closedGone = true }
        withAnimation(.timingCurve(0.55, 0, 0.9, 0.6, duration: 0.36)) { hatchAngle = 90 }
        await wait(0.36)
        // aynı hareketle tavanın üstüne kalkar, amortisörlerle yumuşakça oturur
        withAnimation(.spring(response: 0.55, dampingFraction: 0.72)) { openAngle = 0 }
        await wait(0.6)                                                    // ~3,2 s
        withAnimation(.easeOut(duration: 0.8)) { halo = true }
        withAnimation(.easeInOut(duration: 1.0)) { shine = 1 }
        await wait(0.8)                                                    // 3,6 s
        withAnimation(.easeOut(duration: 0.3)) { loaderIn = true }
        withAnimation(.linear(duration: 1.0).repeatForever(autoreverses: false)) { spin = true }
        await wait(1.4)                                                    // 5,0 s
        finish()
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        onFinish()
    }
}

#Preview { SplashView(onFinish: {}) }
