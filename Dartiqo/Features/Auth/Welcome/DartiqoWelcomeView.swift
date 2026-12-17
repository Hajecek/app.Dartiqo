import SwiftUI

/// Úvodní obrazovka pro nepřihlášené: chromové logo Dartiqo uprostřed soustředných vln
/// ve žlutém světle značky. Přihlášení a registrace se otevírají v `AuthenticationSheet`.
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
        return GeometryReader { outer in
            let safeTop = outer.safeAreaInsets.top
            ZStack {
            GeometryReader { geo in
                let logoSize = min(geo.size.width * 0.46, 220)
                let parallax = CGSize(width: tilt.width * 10, height: tilt.height * 10)
                let center = CGPoint(x: geo.size.width / 2 + parallax.width, y: geo.size.height * 0.47 + parallax.height)
                ZStack {
                    AmbientLightingView(time: time, tilt: tilt, intensity: intro.progress(.background, at: date))
                    RadialWavesView(
                        center: center,
                        obstacle: Self.dynamicIsland(screenWidth: geo.size.width, screenHeight: geo.size.height, safeTop: safeTop),
                        time: time,
                        reveal: intro.progress(.rings, at: date)
                    )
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
    }

    /// Přibližná poloha Dynamic Islandu. Systém ji nezveřejňuje; telefony s ostrůvkem mají horní
    /// bezpečnou oblast aspoň 51 bodů a ostrůvek 126 × 37 bodů zhruba 11 bodů od horního okraje.
    private static func dynamicIsland(screenWidth: CGFloat, screenHeight: CGFloat, safeTop: CGFloat) -> CGRect? {
        guard UIDevice.current.userInterfaceIdiom == .phone, safeTop >= 51, screenHeight > screenWidth else { return nil }
        let size = CGSize(width: 126, height: 37.33)
        return CGRect(x: (screenWidth - size.width) / 2, y: 11.33, width: size.width, height: size.height)
    }

    private func headline(progress: Double) -> some View {
        // Stejný styl jako „VÍTEJ“ na Domů: SF v řezu black, rozšířené, velkými písmeny a v chromu.
        VStack(spacing: 6) {
            Text("POČÍTÁME ZA TEBE")
                .font(.system(size: 15, weight: .heavy).width(.expanded))
                .tracking(4)
                .foregroundStyle(WelcomePalette.glow)
            Text("ZAHOĎ KŘÍDU.")
                .font(.system(size: 38, weight: .black).width(.expanded))
                .kerning(-1.4)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(ProfileChrome.gradient)
                .shadow(color: .black.opacity(0.5), radius: 8, y: 4)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Počítáme za tebe. Zahoď křídu.")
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
                    Text("Začít")
                    Image(systemName: "arrow.right")
                        .font(.system(size: 15, weight: .bold))
                }
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(WelcomePalette.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(WelcomePalette.glow, in: Capsule())
                .shadow(color: WelcomePalette.glow.opacity(0.4), radius: 24, y: 8)
                .contentShape(Capsule())
            }
            .buttonStyle(WelcomePressStyle())

            Button {
                sheet = .signIn
            } label: {
                Text("Přihlásit se")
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
    static let oled = Color(white: 0.008)
    /// Pozadí sheetu nahoře.
    static let panel = Color(white: 0.075)
    /// Teplý stín u okrajů obrazovky.
    static let edgeShade = Color(red: 0.07, green: 0.065, blue: 0.0)
    /// Doběh rohových světel.
    static let glowMid = Color(red: 0.55, green: 0.52, blue: 0.0)
    /// Značková žlutá: světla, záře, hlavní tlačítka a zvýraznění.
    static let glow = Theme.brand
    /// Bledě žluté linie soustředných kružnic.
    static let ringTint = Color(red: 1.0, green: 0.98, blue: 0.7)
    static let bodyMetal = Color(white: 0.06)
    static let ink = Color.black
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
