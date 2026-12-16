import SwiftUI
import UIKit
import DistortionWavesKit

/// Vlna po odeslání příspěvku nebo Story: kruh se rozevře od tlačítka („Přidat“, „Sdílet“) a odnese
/// editor do potvrzení.
///
/// Composer obsahuje UIKit pohledy (editor, sklo), které shader neprožene, proto vlna ohýbá snímek
/// okna pořízený těsně před ní. Běží ve vlastním okně nad vším, takže composer pod ní může hned
/// zmizet a po doznění se odkryje feed s novým příspěvkem.
@MainActor
enum SocialSentWave {
    private static var window: UIWindow?

    /// Co potvrzení pod vlnou říká.
    enum Kind {
        case post, story
        /// Bez potvrzení: vlna odnese obrazovku a odkryje živou aplikaci pod sebou (návrat ze zápasu
        /// na Domů). Okno vlny nebere dotyky, ať jde na Domů hned ťukat.
        case reveal
        /// Jako `reveal`, jen svižnější: přepnutí mezi Dartiqo a Social z kulatého tlačítka v liště.
        case flip

        /// Bez potvrzovací obrazovky, vlna odkryje živou appku pod sebou.
        var revealsApp: Bool { self == .reveal || self == .flip }
    }

    /// - Parameters:
    ///   - source: rámeček tlačítka v souřadnicích okna (`.global`).
    ///   - onLaunch: zavolá se, jakmile vlna opustí tlačítko.
    /// - Returns: `false`, když už jiná vlna běží (nová se nespustí).
    @discardableResult
    static func play(from source: CGRect, kind: Kind = .post, onLaunch: (() -> Void)? = nil) -> Bool {
        guard window == nil,
              let scene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive }),
              let key = scene.keyWindow else { return false }

        let snapshot = UIGraphicsImageRenderer(bounds: key.bounds).image { _ in
            key.drawHierarchy(in: key.bounds, afterScreenUpdates: false)
        }

        let overlay = UIWindow(windowScene: scene)
        overlay.windowLevel = .alert + 1
        overlay.backgroundColor = .clear
        let host = UIHostingController(rootView: SocialSentWaveView(snapshot: snapshot, source: source, kind: kind, onLaunch: onLaunch) {
            window?.isHidden = true
            window = nil
        })
        host.view.backgroundColor = .clear
        host.safeAreaRegions = []
        overlay.rootViewController = host
        overlay.isUserInteractionEnabled = !kind.revealsApp
        overlay.isHidden = false
        window = overlay
        return true
    }
}

private struct SocialSentWaveView: View {
    let snapshot: UIImage
    let source: CGRect
    let kind: SocialSentWave.Kind
    var onLaunch: (() -> Void)?
    let onDone: () -> Void

    @State private var revealed = false
    @State private var shown = true
    /// Vlna opustila tlačítko: potvrzení pod ní naskočí a ťukne haptika.
    @State private var launched = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Kruh od tlačítka v teplých barvách Dartiqo (žlutá → oranžová jako záře na Domů a ve feedu).
    /// Oproti výchozímu delší nádech k tlačítku, pomalejší a mohutnější vlna, víc jisker a barva
    /// na okrajích drží déle.
    private static let style: DistortionWaveStyle = {
        var style = DistortionWaveStyle.center
        style.anticipation = 0.7
        style.pull = 32
        style.inhale = 72
        style.gatherGlow = 0.6
        style.travel = 2.9
        style.amplitude = 42
        style.lensWidth = 180
        style.aberration = 0.95
        style.swell = 28
        style.blur = 22
        style.strength = 1
        style.tail = 380
        style.rimWidth = 18
        style.rimStrength = 0.95
        style.rimPulse = 0.85
        style.linger = 0
        style.rimFade = 3.4
        style.hairlineLinger = 0.8
        style.particleCount = 120
        style.particleSize = 2.2
        style.particleReach = 190
        style.particleLife = 2.8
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

    /// Přepnutí Dartiqo ↔ Social: stejná vlna, kratší nádech a rychlejší běh, ať přepínání nezdržuje.
    private static let quick: DistortionWaveStyle = {
        var style = Self.style
        style.anticipation = 0.38
        style.travel = 1.7
        style.particleLife = 1.8
        style.rimFade = 2.2
        style.hairlineLinger = 0.5
        return style
    }()

    var body: some View {
        DistortionWave(
            isRevealed: revealed,
            source: source,
            style: kind == .flip ? Self.quick : Self.style,
            appearance: .dark,
            onLaunch: { _ in
                launched = true
                leave(after: kind == .flip ? 1.7 : 2.9)
            }
        ) {
            Image(uiImage: snapshot)
                .resizable()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } revealed: {
            if kind.revealsApp {
                Color.clear
            } else {
                SocialSentScreen(appeared: launched, kind: kind)
            }
        }
        .ignoresSafeArea()
        .opacity(shown ? 1 : 0)
        .scaleEffect(shown || reduceMotion ? 1 : 1.04)
        // Lehké ťuknutí při nádechu k tlačítku, úspěch ve chvíli, kdy vlna vyrazí.
        .sensoryFeedback(.impact(weight: .light, intensity: 0.6), trigger: revealed)
        .sensoryFeedback(.success, trigger: launched)
        .onChange(of: launched) { _, now in
            if now { onLaunch?() }
        }
        .task {
            // Vlna si první snímek předkreslí (shadery, text); spuštění hned by ho zaseklo.
            try? await Task.sleep(for: .milliseconds(200))
            revealed = true
            if reduceMotion {
                launched = true
                leave(after: 1.6)
            }
        }
    }

    /// Potvrzení chvíli zůstane a pak se rozplyne do feedu (barvy okrajů doznívají s ním).
    private func leave(after delay: Double) {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(delay))
            withAnimation(.easeInOut(duration: 0.6)) { shown = false } completion: { onDone() }
        }
    }
}

/// Potvrzení pod vlnou. Jen tvary a text na neprůhledném pozadí: materiály a UIKit shader neprožene.
/// Naskočí, jakmile vlna opustí tlačítko: kolečko vyskočí, fajfka se dokreslí, záře pulzne a text vyjede.
private struct SocialSentScreen: View {
    let appeared: Bool
    let kind: SocialSentWave.Kind
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // Černá plocha dává rozměr celé obrazovky; vše ostatní je nad ní vystředěné. Záře (440 bodů)
        // je širší než telefon: v ZStacku by ho roztáhla a potvrzení by ujelo doprava.
        Color.black.overlay {
            LinearGradient(colors: [Theme.brand.opacity(0.22), Theme.brand.opacity(0.06), .clear], startPoint: .top, endPoint: .center)
            // Teplá záře za fajfkou.
            Circle()
                .fill(RadialGradient(colors: [Theme.brand.opacity(0.35), Color(red: 1, green: 0.55, blue: 0).opacity(0.12), .clear], center: .center, startRadius: 10, endRadius: 220))
                .frame(width: 440, height: 440)
                .scaleEffect(appeared ? 1 : 0.3)
                .opacity(appeared ? 1 : 0)
                .animation(reduceMotion ? .easeOut(duration: 0.3) : .easeOut(duration: 1.4).delay(0.15), value: appeared)
                .offset(y: -40)
        }
        .overlay {
            VStack(spacing: 20) {
                ZStack {
                    Circle()
                        .stroke(Theme.brand.opacity(0.5), lineWidth: 2)
                        .frame(width: 84, height: 84)
                        .scaleEffect(appeared ? 1.9 : 1)
                        .opacity(appeared ? 0 : 0.9)
                        .animation(reduceMotion ? nil : .easeOut(duration: 1.1).delay(0.35), value: appeared)
                    Circle()
                        .fill(Theme.brand)
                        .frame(width: 84, height: 84)
                        .scaleEffect(appeared ? 1 : 0.2)
                        .animation(reduceMotion ? .easeOut(duration: 0.3) : .spring(response: 0.5, dampingFraction: 0.55).delay(0.2), value: appeared)
                    SocialCheckmark()
                        .trim(from: 0, to: appeared ? 1 : 0)
                        .stroke(.black, style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
                        .frame(width: 34, height: 26)
                        .offset(y: 1)
                        .animation(reduceMotion ? .easeOut(duration: 0.3) : .easeOut(duration: 0.4).delay(0.45), value: appeared)
                }
                VStack(spacing: 6) {
                    Text(title)
                        .font(.system(size: 24, weight: .heavy))
                        .foregroundStyle(.white)
                    Text(subtitle)
                        .font(.system(size: 15, weight: .medium))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white.opacity(0.6))
                }
                .offset(y: appeared || reduceMotion ? 0 : 18)
                .opacity(appeared ? 1 : 0)
                .animation(.easeOut(duration: 0.6).delay(reduceMotion ? 0 : 0.55), value: appeared)
            }
            .padding(.horizontal, 32)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibility)
    }

    // Story se nahrává až po zavření builderu, proto „na cestě“: hotová je, až kroužek v řadě dojede.
    private var title: LocalizedStringKey {
        kind == .post ? "Příspěvek je venku" : "Story je na cestě"
    }

    private var subtitle: LocalizedStringKey {
        kind == .post ? "Hráči ho uvidí ve feedu." : "Jakmile se nahraje, objeví se v řadě Stories."
    }

    private var accessibility: LocalizedStringKey {
        kind == .post ? "Příspěvek je zveřejněný" : "Story se nahrává"
    }
}

/// Fajfka jako tah, ať se dá dokreslit přes `trim`.
private struct SocialCheckmark: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY + rect.height * 0.05))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.36, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        return path
    }
}
