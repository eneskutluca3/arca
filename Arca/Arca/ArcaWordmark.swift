//
//  ArcaWordmark.swift
//  Arca
//
//  ARCA yazısı (16.12 gece): resim yerine harf iskeletinden çizilir, böylece her boyutta keskin ve
//  istenen kalınlıkta olur. Şekil özgün yazıyla aynı (çatı gibi A'lar, içe bakan oklar gibi R ve C);
//  kalınlaşınca harfler birbirine yapışmasın diye aralık biraz açıldı. Ana ekranda ve açılışta kullanılır.
//

import SwiftUI

struct ArcaWordmark: Shape {
    /// Yalnız bu harf (0: A, 1: R, 2: C, 3: A); nil ise hepsi
    var letter: Int? = nil
    /// Harf aralığı (özgün yazının genişliğine oranla)
    static let gap: CGFloat = 0.045
    /// Çizgi kalınlığı: yazı genişliğine oranla ("orta")
    static let weight: CGFloat = 0.0364
    /// Yükseklik / genişlik (çizgi kalınlığı hariç)
    static let aspect: CGFloat = 0.215 / (0.9629 + 3 * gap)

    private static let letterOf = [0, 1, 1, 2, 3]
    private static let minX: CGFloat = 0.0178, minY: CGFloat = 0.0178

    func path(in rect: CGRect) -> Path {
        let span = 0.9629 + 3 * Self.gap
        let s = rect.width / span
        var p = Path()
        for (i, stroke) in ArcaWordmarkPath.strokes.enumerated() {
            if let letter, Self.letterOf[i] != letter { continue }
            let dx = CGFloat(Self.letterOf[i]) * Self.gap
            func pt(_ q: CGPoint) -> CGPoint {
                CGPoint(x: rect.minX + (q.x + dx - Self.minX) * s, y: rect.minY + (q.y - Self.minY) * s)
            }
            guard let first = stroke.first else { continue }
            p.move(to: pt(first))
            for q in stroke.dropFirst() { p.addLine(to: pt(q)) }
        }
        return p
    }
}

/// Belirli genişlikte, çizgisi kalınlığa göre içeriden taşmayacak şekilde çizilmiş ARCA yazısı.
/// progress 0→1 iken dört harf neredeyse aynı anda, soldan sağa küçük gecikmeyle çizilir (16.12 gece).
/// Animatable: ilerleme her karede yeniden hesaplanır, gecikme bu sayede görünür.
struct ArcaWordmarkView: View, Animatable {
    var width: CGFloat
    var progress: CGFloat = 1
    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }
    private static let stagger: CGFloat = 0.12      // harfler arası gecikme (toplam sürenin oranı)

    private func letterProgress(_ k: Int) -> CGFloat {
        let span = 1 - 3 * Self.stagger
        return min(max((progress - CGFloat(k) * Self.stagger) / span, 0), 1)
    }

    var body: some View {
        let lw = width * ArcaWordmark.weight
        ZStack {
            ForEach(0..<4, id: \.self) { k in
                ArcaWordmark(letter: k)
                    .trim(from: 0, to: letterProgress(k))
                    .stroke(style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))
            }
        }
        .frame(width: width, height: width * ArcaWordmark.aspect)
        .padding(lw / 2)
    }
}
