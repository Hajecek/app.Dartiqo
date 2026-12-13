import SwiftUI
import UIKit
import DistortionWavesKit

/// Vlna po odeslání příspěvku: kruh se rozevře od tlačítka „Přidat“ a odnese composer do potvrzení.
///
/// Composer obsahuje UIKit pohledy (editor, sklo), které shader neprožene, proto vlna ohýbá snímek
/// okna pořízený těsně před ní. Běží ve vlastním okně nad vším, takže composer pod ní může hned
/// zmizet a po doznění se odkryje feed s novým příspěvkem.
@MainActor
enum SocialSentWave {
    private static var window: UIWindow?

    /// - Parameter source: rámeček tlačítka v souřadnicích okna (`.global`).
    static func play(from source: CGRect) {
        guard window == nil,
              let scene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive }),
              let key = scene.keyWindow else { return }

        let snapshot = UIGraphicsImageRenderer(bounds: key.bounds).image { _ in
            key.drawHierarchy(in: key.bounds, afterScreenUpdates: false)
        }

        let overlay = UIWindow(windowScene: scene)
        overlay.windowLevel = .alert + 1
        overlay.backgroundColor = .clear
        let host = UIHostingController(rootView: SocialSentWaveView(snapshot: snapshot, source: source) {
            window?.isHidden = true
            window = nil
        })
        host.view.backgroundColor = .clear
        host.safeAreaRegions = []
        overlay.rootViewController = host
        overlay.isHidden = false
        window = overlay
    }
}

private struct SocialSentWaveView: View {
    let snapshot: UIImage
    let source: CGRect
    let onDone: () -> Void

    @State private var revealed = false
    @State private var shown = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Kruh od tlačítka v teplých barvách Dartiqo (žlutá → oranžová jako záře na Domů a ve feedu).
    private static let style: DistortionWaveStyle = {
        var style = DistortionWaveStyle.center
        style.palette = DistortionWavePalette(
            colors: [
                DistortionWaveColor(hex: 0xFEFC03), DistortionWaveColor(hex: 0xFFC300),
                DistortionWaveColor(hex: 0xFF8A00), DistortionWaveColor(hex: 0xFFF35C),
                DistortionWaveColor(hex: 0xFFB347), DistortionWaveColor(hex: 0xFF6A00),
                DistortionWaveColor(hex: 0xFFD60A),
            ],
            ahead: DistortionWaveColor(hex: 0xFFFBB0),
            behind: DistortionWaveColor(hex: 0xFF7A00)
        )
        return style
    }()

    var body: some View {
        DistortionWave(
            isRevealed: revealed,
            source: source,
            style: Self.style,
            appearance: .dark,
            onLaunch: { _ in leave(after: 1.8) }
        ) {
            Image(uiImage: snapshot)
                .resizable()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } revealed: {
            SocialSentScreen()
        }
        .ignoresSafeArea()
        .opacity(shown ? 1 : 0)
        .task {
            // Vlna si první snímek předkreslí (shadery, text); spuštění hned by ho zaseklo.
            try? await Task.sleep(for: .milliseconds(200))
            revealed = true
            if reduceMotion { leave(after: 1.1) }
        }
    }

    /// Potvrzení chvíli zůstane a pak se rozplyne do feedu (barvy okrajů doznívají s ním).
    private func leave(after delay: Double) {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(delay))
            withAnimation(.easeOut(duration: 0.45)) { shown = false } completion: { onDone() }
        }
    }
}

/// Potvrzení pod vlnou. Jen tvary a text na neprůhledném pozadí: materiály a UIKit shader neprožene.
private struct SocialSentScreen: View {
    var body: some View {
        ZStack {
            Color.black
            LinearGradient(colors: [Theme.brand.opacity(0.22), Theme.brand.opacity(0.06), .clear], startPoint: .top, endPoint: .center)
            VStack(spacing: 18) {
                Image(systemName: "checkmark")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 84, height: 84)
                    .background(Theme.brand, in: Circle())
                VStack(spacing: 6) {
                    Text("Příspěvek je venku")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Hráči ho uvidí ve feedu.")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Příspěvek je zveřejněný")
    }
}
