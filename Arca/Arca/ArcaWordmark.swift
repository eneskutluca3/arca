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
struct ArcaWordmarkView: View {
    var width: CGFloat
    var progress: CGFloat = 1
    var body: some View {
        let lw = width * ArcaWordmark.weight
        ArcaWordmark()
            .trim(from: 0, to: progress)
            .stroke(style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))
            .frame(width: width, height: width * ArcaWordmark.aspect)
            .padding(lw / 2)
    }
}
