//
//  SplashView.swift
//  Arca
//
//  Açılış animasyonu (14.12): uygulama ikonu yumuşakça büyüyerek gelir, ardından Enes'in tasarladığı
//  geometrik ARCA yazısı kalemle yazılıyormuş gibi çizilir, alt başlık belirir ve ekran ana sayfaya geçer.
//  Toplam ~2,2 s; dokununca hemen geçilir. "Hareketi azalt" açıksa yalnızca kısa bir solma yapılır.
//

import SwiftUI

/// ARCA yazısının çizgilerinin orta hattı (docs/logo/arca_yazi.png). Yazı resimden gelir; bu yol yalnızca
/// açılışta yazının kalemle çiziliyormuş gibi ortaya çıkması için maske olarak kullanılır. Noktalar resmin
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
    @State private var iconIn = false
    @State private var draw: CGFloat = 0
    @State private var subtitle = false
    @State private var finished = false

    /// Logonun laciverti; karanlık modda okunması için açık tonu
    private let navy = Color(UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(red: 0.85, green: 0.90, blue: 0.98, alpha: 1)
        : UIColor(red: 0.0, green: 0.12, blue: 0.31, alpha: 1) })

    var body: some View {
        GeometryReader { geo in
            let w = min(geo.size.width * 0.62, 320)
            VStack(spacing: 28) {
                Image("SplashIcon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: w * 0.62, height: w * 0.62)
                    .clipShape(RoundedRectangle(cornerRadius: w * 0.62 * 0.225, style: .continuous))
                    .shadow(color: navy.opacity(0.25), radius: 18, y: 10)
                    .scaleEffect(iconIn ? 1 : 0.6)
                    .opacity(iconIn ? 1 : 0)

                Image("ArcaYazi")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(navy)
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

                Text("bagaj yükleme asistanı")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(.secondary)
                    .opacity(subtitle ? 1 : 0)
                    .offset(y: subtitle ? 0 : 6)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color(.systemBackground))
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Arca, bagaj yükleme asistanı")
        .task { await run() }
    }

    private func run() async {
        if reduceMotion {
            iconIn = true; draw = 1; subtitle = true
            try? await Task.sleep(for: .milliseconds(700))
            finish(); return
        }
        withAnimation(.spring(response: 0.55, dampingFraction: 0.72)) { iconIn = true }
        try? await Task.sleep(for: .milliseconds(350))
        withAnimation(.easeInOut(duration: 1.1)) { draw = 1 }
        try? await Task.sleep(for: .milliseconds(1000))
        withAnimation(.easeOut(duration: 0.35)) { subtitle = true }
        try? await Task.sleep(for: .milliseconds(800))
        finish()
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        onFinish()
    }
}

#Preview { SplashView(onFinish: {}) }
