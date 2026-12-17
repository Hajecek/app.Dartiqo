import SwiftUI

// MARK: - Pozadí hracího pole

/// Rozmazané pozadí hracího pole: velké měkké skvrny v barvě klubu a doplňkové modré, které se pomalu
/// přelévají, a jemné světlo za formací. Žádné ostré tvary, aby karty hráčů vystoupily do popředí.
/// Animace stojí při Omezit pohyb. Jen dekorace – bez interakce a mimo VoiceOver.
struct FantasyStageBackdrop: View {
    var accent: Color = Theme.brand
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let electric = Color(red: 0.28, green: 0.34, blue: 1.0)
    private static let violet = Color(red: 0.62, green: 0.30, blue: 0.95)

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20, paused: reduceMotion)) { context in
            let t = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                let w = size.width, h = size.height
                ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(white: 0.035)))
                ctx.addFilter(.blur(radius: min(w, h) * 0.16))
                func blob(_ x: Double, _ y: Double, _ r: Double, _ color: Color) {
                    let rr = r * w
                    ctx.fill(Path(ellipseIn: CGRect(x: x * w - rr, y: y * h - rr, width: rr * 2, height: rr * 2)), with: .color(color))
                }
                blob(0.22 + 0.10 * sin(t * 0.21), 0.10 + 0.05 * cos(t * 0.17), 0.46, accent.opacity(0.34))
                blob(0.84 + 0.08 * cos(t * 0.19), 0.30 + 0.08 * sin(t * 0.23), 0.40, Self.electric.opacity(0.30))
                blob(0.30 + 0.12 * cos(t * 0.15), 0.82 + 0.05 * sin(t * 0.2), 0.38, Self.violet.opacity(0.20))
                blob(0.78 + 0.07 * sin(t * 0.13), 0.92, 0.34, accent.opacity(0.16))
                // Měkké světlo za formací
                ctx.fill(Path(ellipseIn: CGRect(x: w * 0.12, y: h * 0.28, width: w * 0.76, height: h * 0.42)),
                         with: .color(.white.opacity(0.07)))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
