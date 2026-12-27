import SwiftUI

/// Přechod mezi Dartiqo a sociální sítí po klepnutí na tlačítko v liště.
/// Sociální síť se rozbalí jako kruh přímo z tlačítka: cestou se zaostří a usadí z lehkého přiblížení,
/// po okraji kruhu běží světlo značky. Dartiqo za ní ustoupí do hloubky, rozmaže se a ztmavne.
/// Zpátky se všechno přehraje obráceně a kruh se stáhne do stejného tlačítka.
struct SocialDialTransition<Home: View, Social: View>: View {
    @Environment(SocialSwitch.self) private var social
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ViewBuilder var home: Home
    @ViewBuilder var socialScreen: Social

    var body: some View {
        GeometryReader { geo in
            let p = social.progress
            let c = min(max(p, 0), 1)
            let motion = !reduceMotion
            let center = social.buttonCenter ?? CGPoint(x: 86, y: 84)
            let radius = maxRadius(from: center, in: geo.size) * c
            let anchor = UnitPoint(x: center.x / max(geo.size.width, 1), y: center.y / max(geo.size.height, 1))

            ZStack {
                home
                    .ignoresSafeArea()
                    .overlay {
                        Color.black.opacity((motion ? 0.55 : 0) * c)
                            .ignoresSafeArea()
                            .allowsHitTesting(false)
                    }
                    .blur(radius: motion ? 10 * c : 0)
                    .scaleEffect(motion ? 1 - 0.06 * c : 1, anchor: anchor)
                    .allowsHitTesting(!social.isOpen && !social.moving)
                    .accessibilityHidden(social.isOpen)

                // Sociální síť je v hierarchii pořád, jen schovaná. Při prvním otevření se tak nic nestaví.
                socialScreen
                    .ignoresSafeArea()
                    .blur(radius: motion ? 14 * (1 - c) * (1 - c) : 0)
                    .scaleEffect(motion ? 1.08 - 0.08 * c : 1, anchor: anchor)
                    .clipShape(RevealCircle(center: center, radius: motion && c > 0 && c < 1 ? radius : nil))
                    .opacity(motion ? (c > 0 ? 1 : 0) : c)
                    .allowsHitTesting(social.isOpen && !social.moving)
                    .accessibilityHidden(!social.isOpen)

                // Světlo značky na okraji kruhu: rozsvítí se při startu a na konci zhasne.
                if motion && c > 0.001 && c < 0.999 {
                    Circle()
                        .strokeBorder(Theme.brand.opacity(0.9), lineWidth: 2)
                        .background(
                            Circle()
                                .strokeBorder(Theme.brand.opacity(0.6), lineWidth: 18)
                                .blur(radius: 16)
                        )
                        .frame(width: radius * 2, height: radius * 2)
                        .position(center)
                        .opacity(sin(.pi * Double(c)) * 0.8)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
        }
        .ignoresSafeArea()
        .background(Color.black.ignoresSafeArea())
    }

    /// Poloměr, při kterém kruh z tlačítka zakryje celý displej (k nejvzdálenějšímu rohu).
    private func maxRadius(from center: CGPoint, in size: CGSize) -> CGFloat {
        let dx = max(center.x, size.width - center.x)
        let dy = max(center.y, size.height - center.y)
        return (dx * dx + dy * dy).squareRoot() + 8
    }
}

/// Kruh z tlačítka, kterým je Social během přechodu vidět. Bez poloměru celá obrazovka: pod kruhem systém
/// nepozná roh okna a v zúženém okně iPadu by tlačítko Zpět i logo zajely pod ovládání okna.
private struct RevealCircle: Shape {
    let center: CGPoint
    let radius: CGFloat?

    func path(in rect: CGRect) -> Path {
        guard let radius else { return Path(rect) }
        return Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }
}
