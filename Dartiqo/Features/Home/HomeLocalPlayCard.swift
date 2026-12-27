import SwiftUI

/// Hrát lokálně ve velkém okně: hlavní karta celé obrazovky s terčem vpravo.
/// Klepnutí a podržení řeší `HomeView`, stejně jako u tlačítka na telefonu.
struct HomeLocalPlayCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Label("PODRŽ PRO RYCHLOU HRU", systemImage: "hand.tap.fill")
                .font(.system(size: 12, weight: .bold))
                .kerning(1)
                .foregroundStyle(.black.opacity(0.5))
            Spacer(minLength: 12)
            HStack(alignment: .bottom, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Hrát lokálně")
                        .font(.system(size: 50, weight: .black).width(.expanded))
                        .kerning(-1.8)
                        .foregroundStyle(.black)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text("S kamarády u jednoho terče nebo proti botům")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.black.opacity(0.55))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 0)
                Image(systemName: "play.fill")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(Theme.brand)
                    .frame(width: 72, height: 72)
                    .background(Color.black, in: Circle())
                    .accessibilityHidden(true)
            }
        }
        .padding(26)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background { HomeBoardArt() }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
    }
}

/// Jemně nakreslený terč, který vyjíždí z pravého okraje karty.
private struct HomeBoardArt: View {
    var body: some View {
        Canvas { context, size in
            // Střed je vpravo nahoře, ať ho nezakryje tlačítko.
            let radius = size.height * 0.92
            let center = CGPoint(x: size.width - size.height * 0.5, y: size.height * 0.3)
            // Poloměry podle skutečného terče: double, triple, vnější a vnitřní střed.
            let rings: [(CGFloat, CGFloat)] = [(0.094, 0.582), (0.582, 0.629), (0.629, 0.953), (0.953, 1)]
            let slice = Double.pi / 10
            for segment in 0..<20 {
                let start = Double(segment) * slice - slice / 2
                for (index, ring) in rings.enumerated() {
                    let scoring = index % 2 == 1
                    let dark = segment.isMultiple(of: 2)
                    var path = Path()
                    path.addArc(center: center, radius: radius * ring.1, startAngle: .radians(start), endAngle: .radians(start + slice), clockwise: false)
                    path.addArc(center: center, radius: radius * ring.0, startAngle: .radians(start + slice), endAngle: .radians(start), clockwise: true)
                    path.closeSubpath()
                    let shade = scoring ? (dark ? 0.2 : 0.11) : (dark ? 0.08 : 0.025)
                    context.fill(path, with: .color(.black.opacity(shade)))
                }
            }
            func disc(_ part: CGFloat, _ color: Color) {
                let r = radius * part
                context.fill(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: 2 * r, height: 2 * r)), with: .color(color))
            }
            disc(0.094, .black.opacity(0.14))
            disc(0.045, Theme.brand)
        }
        .accessibilityHidden(true)
    }
}
