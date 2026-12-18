import SwiftUI

/// Šipkařský dres s krátkým rukávem a límečkem (jednotkový obrys 100 × 90).
struct FantasyShirt: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 100, sy = rect.height / 90
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy) }
        var path = Path()
        path.move(to: p(36, 4))
        path.addQuadCurve(to: p(64, 4), control: p(50, 16))
        path.addLine(to: p(84, 10))
        path.addLine(to: p(100, 30))
        path.addLine(to: p(88, 42))
        path.addLine(to: p(80, 36))
        path.addLine(to: p(81, 86))
        path.addQuadCurve(to: p(19, 86), control: p(50, 92))
        path.addLine(to: p(20, 36))
        path.addLine(to: p(12, 42))
        path.addLine(to: p(0, 30))
        path.addLine(to: p(16, 10))
        path.closeSubpath()
        return path
    }
}
