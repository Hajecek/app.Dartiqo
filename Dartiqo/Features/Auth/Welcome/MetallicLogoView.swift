import SwiftUI

/// Původní logo Dartiqo (D s vyříznutou šipkou) jako leštěný chrom.
/// Vrstvy: modrá záře, tmavé kovové tělo pro hloubku, chromové D a šipka zvlášť přes Metal shader
/// se zkosenými hranami. Logo levituje a pomalu se natáčí v rozsahu zhruba ±8°.
struct MetallicLogoView: View {
    var size: CGFloat
    /// Nepřetržitý čas v sekundách (pod Reduce Motion stojí na nule, logo je klidné).
    var time: Double
    var tilt: CGSize
    /// Intro: 0 = skryté, 1 = plně zobrazené.
    var reveal: Double

    private var height: CGFloat { size * 296 / 300 }
    private var bevel: CGFloat { max(3, size * 0.03) }

    var body: some View {
        let yaw = max(-8, min(8, 5.5 * sin(time * 2 * .pi / 13) + 4 * tilt.width))
        let pitch = max(-8, min(8, 3 * sin(time * 2 * .pi / 9.5) - 4 * tilt.height))
        let lift = 5 * sin(time * 2 * .pi / 5.2)
        let light = CGPoint(
            x: tilt.width * 0.8 + 0.25 * sin(time * 0.35),
            y: tilt.height * 0.8 + 0.15 * cos(time * 0.29)
        )
        let glowPulse = 0.5 + 0.12 * sin(time * 0.8)

        ZStack {
            Silhouette()
                .foregroundStyle(WelcomePalette.electric)
                .blur(radius: size * 0.08)
                .opacity(glowPulse * reveal)
            ForEach(1..<6, id: \.self) { layer in
                Silhouette()
                    .foregroundStyle(WelcomePalette.bodyMetal)
                    .offset(x: CGFloat(layer) * 0.6 * (1 - yaw / 10), y: CGFloat(layer) * 0.85)
            }
            chrome(LetterWithCutout(), finish: 0, light: light)
            chrome(DartPiece(), finish: 1, light: light)
                .shadow(color: .black.opacity(0.5), radius: 1.5, x: 0.5, y: 1)
        }
        .frame(width: size, height: height)
        .rotation3DEffect(.degrees(yaw), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
        .rotation3DEffect(.degrees(pitch), axis: (x: 1, y: 0, z: 0), perspective: 0.45)
        .offset(y: lift)
        .scaleEffect(0.86 + 0.14 * reveal)
        .blur(radius: (1 - reveal) * 8)
        .opacity(reveal)
        .accessibilityElement()
        .accessibilityLabel("Dartiqo")
        .accessibilityAddTraits(.isImage)
    }

    private func chrome(_ content: some View, finish: Float, light: CGPoint) -> some View {
        content
            .foregroundStyle(.white)
            .frame(width: size, height: height)
            .compositingGroup()
            .layerEffect(
                ShaderLibrary.dartiqoChrome(
                    .float2(CGSize(width: size, height: height)),
                    .float2(light),
                    .float(Float(time)),
                    .float(Float(bevel)),
                    .float(finish)
                ),
                maxSampleOffset: CGSize(width: bevel, height: bevel)
            )
    }
}

/// Celý obrys loga (D včetně šipky).
private struct Silhouette: View {
    var body: some View {
        Image("LogoD").resizable().interpolation(.high).scaledToFit()
    }
}

/// D s vyříznutou šipkou, přesně jako v logu.
private struct LetterWithCutout: View {
    var body: some View {
        Image("LogoD")
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .overlay {
                Image("LogoDart")
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .blendMode(.destinationOut)
            }
    }
}

private struct DartPiece: View {
    var body: some View {
        Image("LogoDart").resizable().interpolation(.high).scaledToFit()
    }
}
