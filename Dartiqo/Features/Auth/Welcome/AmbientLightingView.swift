import SwiftUI

/// Světlo pozadí: OLED černá uprostřed, tmavě modré okraje a elektricky modrá světla
/// v levém horním a pravém dolním rohu. Světla pomalu putují a dýchají, náklon je posune.
struct AmbientLightingView: View {
    /// Nepřetržitý čas v sekundách (pod Reduce Motion stojí na nule).
    var time: Double
    var tilt: CGSize
    /// Intro: 0 = jen černá, 1 = plné světlo.
    var intensity: Double

    var body: some View {
        GeometryReader { geo in
            let reach = max(geo.size.width, geo.size.height)
            let topBreath = 0.86 + 0.14 * sin(time * 0.42)
            let bottomBreath = 0.86 + 0.14 * sin(time * 0.36 + 2.1)
            let drift = CGSize(width: cos(time * 0.21) * 0.035, height: sin(time * 0.17) * 0.03)
            let shift = CGSize(width: -tilt.width * 0.035, height: -tilt.height * 0.035)
            ZStack {
                WelcomePalette.oled
                EllipticalGradient(
                    stops: [
                        .init(color: .clear, location: 0.62),
                        .init(color: WelcomePalette.deepBlue.opacity(0.75), location: 1),
                    ],
                    center: .center,
                    startRadiusFraction: 0,
                    endRadiusFraction: 0.62
                )
                RadialGradient(
                    stops: [
                        .init(color: WelcomePalette.hot.opacity(topBreath), location: 0),
                        .init(color: WelcomePalette.electric.opacity(0.9 * topBreath), location: 0.08),
                        .init(color: WelcomePalette.electric.opacity(0.55 * topBreath), location: 0.2),
                        .init(color: WelcomePalette.royal.opacity(0.3 * topBreath), location: 0.45),
                        .init(color: .clear, location: 1),
                    ],
                    center: UnitPoint(x: 0.0 + drift.width + shift.width, y: 0.0 + drift.height + shift.height),
                    startRadius: 0,
                    endRadius: reach * 0.5
                )
                RadialGradient(
                    stops: [
                        .init(color: WelcomePalette.hot.opacity(bottomBreath), location: 0),
                        .init(color: WelcomePalette.electric.opacity(0.9 * bottomBreath), location: 0.08),
                        .init(color: WelcomePalette.electric.opacity(0.5 * bottomBreath), location: 0.18),
                        .init(color: WelcomePalette.royal.opacity(0.28 * bottomBreath), location: 0.42),
                        .init(color: .clear, location: 1),
                    ],
                    center: UnitPoint(x: 1.0 - drift.width + shift.width, y: 0.76 - drift.height + shift.height),
                    startRadius: 0,
                    endRadius: reach * 0.46
                )
                // Hluboká černá kolem loga, aby chrom vynikl.
                RadialGradient(
                    colors: [WelcomePalette.oled, WelcomePalette.oled.opacity(0.85), .clear],
                    center: UnitPoint(x: 0.5 + shift.width, y: 0.47 + shift.height),
                    startRadius: 0,
                    endRadius: geo.size.width * 0.72
                )
            }
            .opacity(intensity)
            .background(Color.black)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
