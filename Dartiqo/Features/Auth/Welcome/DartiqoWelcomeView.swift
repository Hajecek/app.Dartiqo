import SwiftUI

/// Úvodní obrazovka pro nepřihlášené: chromové logo Dartiqo uprostřed soustředných vln
/// v elektricky modrém světle. Přihlášení a registrace se otevírají v `AuthenticationSheet`.
struct DartiqoWelcomeView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var intro = WelcomeAnimationController()
    @State private var motion = MotionParallaxManager()
    @State private var sheet: AuthenticationSheet.Mode?
    /// Intro dohrálo. Pod Reduce Motion se pak animace úplně zastaví.
    @State private var settled = false
    @State private var logoLanded = false

    private var paused: Bool {
        scenePhase != .active || (reduceMotion && settled)
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: paused)) { timeline in
            scene(at: timeline.date)
        }
        .environment(\.colorScheme, .dark)
        .sheet(item: $sheet) { mode in
            AuthenticationSheet(mode: mode)
        }
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.7), trigger: logoLanded)
        .sensoryFeedback(.selection, trigger: sheet)
        .task {
            intro.begin()
            updateMotion()
            try? await Task.sleep(for: .seconds(1.25))
            logoLanded = true
            try? await Task.sleep(for: .seconds(WelcomeAnimationController.duration - 1.25 + 0.1))
            settled = true
        }
        .onChange(of: scenePhase) { updateMotion() }
        .onChange(of: reduceMotion) { updateMotion() }
        .onDisappear { motion.stop() }
    }

    private func updateMotion() {
        if scenePhase == .active && !reduceMotion { motion.start() } else { motion.stop() }
    }

    // MARK: - Scéna

    private func scene(at date: Date) -> some View {
        let time = reduceMotion ? 0 : intro.elapsed(at: date)
        let tilt = reduceMotion ? .zero : motion.tilt
        return ZStack {
            GeometryReader { geo in
                let logoSize = min(geo.size.width * 0.46, 220)
                let parallax = CGSize(width: tilt.width * 10, height: tilt.height * 10)
                let center = CGPoint(x: geo.size.width / 2 + parallax.width, y: geo.size.height * 0.47 + parallax.height)
                ZStack {
                    AmbientLightingView(time: time, tilt: tilt, intensity: intro.progress(.background, at: date))
                    RadialWavesView(center: center, time: time, reveal: intro.progress(.rings, at: date))
                    MetallicLogoView(size: logoSize, time: time, tilt: tilt, reveal: intro.progress(.logo, at: date))
                        .position(x: center.x + tilt.width * 6, y: center.y + tilt.height * 6)
                }
            }
            .ignoresSafeArea()

            GeometryReader { geo in
                VStack(spacing: 0) {
                    headline(progress: intro.progress(.title, at: date))
                        .padding(.top, max(28, geo.size.height * 0.1))
                    Spacer(minLength: 24)
                    buttons(progress: intro.progress(.buttons, at: date))
                        .padding(.bottom, 12)
                }
                .padding(.horizontal, 28)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func headline(progress: Double) -> some View {
        Text("You Have Entered\nthe World of Darts.")
            .font(.system(size: 30, weight: .semibold))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
            .shadow(color: WelcomePalette.electric.opacity(0.35), radius: 18)
            .opacity(progress)
            .offset(y: reduceMotion ? 0 : (1 - progress) * 12)
            .blur(radius: reduceMotion ? 0 : (1 - progress) * 6)
            .accessibilityAddTraits(.isHeader)
    }

    private func buttons(progress: Double) -> some View {
        VStack(spacing: 12) {
            Button {
                sheet = .getStarted
            } label: {
                HStack(spacing: 8) {
                    Text("Get Started")
                    Image(systemName: "arrow.right")
                        .font(.system(size: 15, weight: .bold))
                }
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(WelcomePalette.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(.white, in: Capsule())
                .shadow(color: WelcomePalette.electric.opacity(0.45), radius: 24, y: 8)
                .contentShape(Capsule())
            }
            .buttonStyle(WelcomePressStyle())

            Button {
                sheet = .signIn
            } label: {
                Text("Sign In")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(.white.opacity(0.05), in: Capsule())
                    .overlay(Capsule().strokeBorder(.white.opacity(0.22), lineWidth: 1))
                    .contentShape(Capsule())
            }
            .buttonStyle(WelcomePressStyle())
        }
        .opacity(progress)
        .offset(y: reduceMotion ? 0 : (1 - progress) * 24)
        .allowsHitTesting(progress > 0.5)
    }
}

/// Barvy úvodní obrazovky a přihlašovacího sheetu.
enum WelcomePalette {
    static let oled = Color(red: 0.004, green: 0.008, blue: 0.016)
    static let navy = Color(red: 0.02, green: 0.05, blue: 0.11)
    static let deepBlue = Color(red: 0.0, green: 0.09, blue: 0.3)
    static let royal = Color(red: 0.02, green: 0.22, blue: 0.72)
    static let electric = Color(red: 0.05, green: 0.42, blue: 1.0)
    /// Nejsvětlejší jádro rohových světel.
    static let hot = Color(red: 0.2, green: 0.6, blue: 1.0)
    static let ice = Color(red: 0.62, green: 0.8, blue: 1.0)
    static let steel = Color(red: 0.34, green: 0.44, blue: 0.54)
    static let bodyMetal = Color(red: 0.03, green: 0.06, blue: 0.12)
    static let ink = Color(red: 0.03, green: 0.04, blue: 0.07)
}

/// Jemné zmáčknutí tlačítek.
struct WelcomePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

#if DEBUG
#Preview {
    DartiqoWelcomeView().dartiqoPreview(PreviewSupport.store(activeMatch: false))
}
#endif
