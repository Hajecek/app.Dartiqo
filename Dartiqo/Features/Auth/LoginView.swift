import AuthenticationServices
import SwiftUI

/// Přihlášení k webovému účtu Dartiqo, nebo vstup bez účtu na místní profil.
/// Úvod s chromovým logem uprostřed soustředných kruhů, přihlášení vyjede zespodu na kartě.
struct LoginView: View {
    @ObservedObject private var account = DartiqoAccount.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var identity = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var server = ""
    @State private var showServer = false
    @State private var confirmGuest = false
    @State private var busy = false
    @State private var error: String?
    @State private var appeared = false
    @State private var signingIn = false
    @State private var logoCenter: CGPoint?
    @FocusState private var focus: Field?

    private enum Field { case identity, password }

    private var canLogin: Bool {
        !busy && !identity.trimmingCharacters(in: .whitespaces).isEmpty && !password.isEmpty
    }

    private var modeAnimation: Animation {
        reduceMotion ? .easeInOut(duration: 0.25) : .spring(duration: 0.55, bounce: 0.18)
    }

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 0) {
                    topBar
                    headline
                        .padding(.top, signingIn ? 4 : 28)
                        .reveal(appeared, delay: 0.05, reduceMotion: reduceMotion)
                    Spacer(minLength: signingIn ? 16 : 40)
                    emblem
                        .reveal(appeared, delay: 0, reduceMotion: reduceMotion)
                    Spacer(minLength: signingIn ? 20 : 40)
                    Group {
                        if signingIn {
                            card
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        } else {
                            welcomeButtons
                                .transition(.opacity.combined(with: .scale(scale: 0.96)))
                        }
                    }
                    .reveal(appeared, delay: 0.2, reduceMotion: reduceMotion)
                    registerLink
                        .padding(.top, 16)
                        .reveal(appeared, delay: 0.3, reduceMotion: reduceMotion)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 12)
                .frame(maxWidth: 460)
                .frame(maxWidth: .infinity, minHeight: geo.size.height)
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollBounceBehavior(.basedOnSize)
        }
        .background { LoginBackdrop(center: logoCenter, reduceMotion: reduceMotion) }
        .environment(\.colorScheme, .dark)
        .sheet(isPresented: $showServer) {
            ServerSheet(server: $server, defaultServer: account.serverURL)
        }
        .confirmationDialog("Pokračovat bez přihlášení?", isPresented: $confirmGuest, titleVisibility: .visible) {
            Button("Hrát bez účtu") { account.continueAsGuest() }
            Button("Zrušit", role: .cancel) {}
        } message: {
            Text("Hry a statistiky zůstanou jen v tomto telefonu. Přátelé, web a živý přenos fungují jen s účtem. Přihlásit se můžeš kdykoli v Nastavení.")
        }
        .task {
            if server.isEmpty { server = account.serverURL }
            appeared = true
            let found = await account.adoptLocalServer(preferred: server)
            if !showServer { server = found }
        }
    }

    // MARK: - Části obrazovky

    private var topBar: some View {
        HStack {
            if signingIn {
                Button {
                    focus = nil
                    error = nil
                    withAnimation(modeAnimation) { signingIn = false }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(width: 38, height: 38)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: Circle())
                .accessibilityLabel("Zpět")
                .transition(.opacity)
            }
            Spacer()
            Button { showServer = true } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(width: 38, height: 38)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: Circle())
            .accessibilityLabel("Nastavení serveru")
        }
        .frame(height: 44)
        .padding(.top, 4)
    }

    private var headline: some View {
        Text(signingIn ? "Vítej zpět." : "Vstupuješ do\nsvěta šipek.")
            .font(AppFont.display(signingIn ? 24 : 26, weight: .semibold))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .lineSpacing(2)
            .fixedSize(horizontal: false, vertical: true)
            .contentTransition(.opacity)
            .frame(maxWidth: .infinity)
            .accessibilityAddTraits(.isHeader)
    }

    /// Chromové logo s názvem. Jeho střed určuje střed kruhů v pozadí.
    private var emblem: some View {
        VStack(spacing: signingIn ? 14 : 30) {
            ChromeMark(shimmer: appeared && !reduceMotion)
                .frame(width: signingIn ? 104 : 168)
                .onGeometryChange(for: CGPoint.self) { proxy in
                    let frame = proxy.frame(in: .global)
                    return CGPoint(x: frame.midX, y: frame.midY)
                } action: { logoCenter = $0 }
            Text("DARTIQO")
                .font(.system(size: signingIn ? 16 : 22, weight: .bold))
                .tracking(signingIn ? 6 : 9)
                .foregroundStyle(.white)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Dartiqo")
    }

    private var welcomeButtons: some View {
        VStack(spacing: 12) {
            Button {
                withAnimation(modeAnimation) { signingIn = true }
            } label: {
                HStack(spacing: 8) {
                    Text("Přihlásit se")
                    Image(systemName: "arrow.right")
                        .font(.system(size: 15, weight: .bold))
                }
                .font(AppFont.body(17, weight: .semibold))
                .foregroundStyle(LoginLook.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(.white, in: Capsule())
                .shadow(color: LoginLook.ice.opacity(0.35), radius: 22, y: 6)
                .contentShape(Capsule())
            }
            .buttonStyle(PressScale())

            Button {
                confirmGuest = true
            } label: {
                Text("Hrát bez účtu")
                    .font(AppFont.body(17, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(LoginLook.navy.opacity(0.75), in: Capsule())
                    .overlay(Capsule().strokeBorder(LoginLook.steel, lineWidth: 1))
                    .contentShape(Capsule())
            }
            .buttonStyle(PressScale())
        }
        .disabled(busy)
    }

    /// Přihlášení pohromadě na jedné skleněné kartě.
    private var card: some View {
        VStack(spacing: 12) {
            socialButtons
            divider
            form
        }
        .padding(14)
        .background {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(LoginLook.navy.opacity(0.7))
        }
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .strokeBorder(LoginLook.ice.opacity(0.14), lineWidth: 1)
        }
    }

    private var socialButtons: some View {
        VStack(spacing: 10) {
            SignInWithAppleButton(.continue) { request in
                request.requestedScopes = [.fullName, .email]
            } onCompletion: { result in
                Task { await appleCompleted(result) }
            }
            .signInWithAppleButtonStyle(.white)
            .frame(height: 50)
            .clipShape(Capsule())
            .disabled(busy)

            Button {
                focus = nil
                error = "Přihlášení přes Google připravujeme. Zatím použij Apple nebo e-mail."
            } label: {
                HStack(spacing: 10) {
                    GoogleMark().frame(width: 18, height: 18)
                    Text("Pokračovat přes Google")
                        .font(.system(size: 18, weight: .medium))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(.white.opacity(0.07), in: Capsule())
                .overlay(Capsule().strokeBorder(LoginLook.steel.opacity(0.8), lineWidth: 1))
                .contentShape(Capsule())
            }
            .buttonStyle(PressScale())
            .disabled(busy)
        }
    }

    private var divider: some View {
        HStack(spacing: 12) {
            Rectangle().fill(LoginLook.ice.opacity(0.14)).frame(height: 1)
            Text("nebo e-mailem")
                .font(AppFont.caption(12, weight: .semibold))
                .foregroundStyle(LoginLook.ice.opacity(0.55))
                .textCase(.uppercase)
                .tracking(0.8)
                .fixedSize()
            Rectangle().fill(LoginLook.ice.opacity(0.14)).frame(height: 1)
        }
        .padding(.vertical, 2)
    }

    private var form: some View {
        VStack(spacing: 10) {
            FieldRow(icon: "envelope.fill", focused: focus == .identity) {
                TextField("", text: $identity, prompt: Text("E-mail nebo přezdívka").foregroundStyle(.white.opacity(0.35)))
                    .textContentType(.username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.emailAddress)
                    .focused($focus, equals: .identity)
                    .submitLabel(.next)
                    .onSubmit { focus = .password }
            }
            FieldRow(icon: "lock.fill", focused: focus == .password) {
                Group {
                    if showPassword {
                        TextField("", text: $password, prompt: Text("Heslo").foregroundStyle(.white.opacity(0.35)))
                    } else {
                        SecureField("", text: $password, prompt: Text("Heslo").foregroundStyle(.white.opacity(0.35)))
                    }
                }
                .textContentType(.password)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($focus, equals: .password)
                .submitLabel(.go)
                .onSubmit { if canLogin { Task { await login() } } }
                Button { showPassword.toggle() } label: {
                    Image(systemName: showPassword ? "eye.slash" : "eye")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.45))
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 36, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(showPassword ? "Skrýt heslo" : "Zobrazit heslo")
            }

            if let error {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.circle.fill")
                    Text(error).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(Color(red: 1, green: 0.55, blue: 0.52))
                .padding(12)
                .background(Color(red: 1, green: 0.3, blue: 0.28).opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            Button {
                focus = nil
                Task { await login() }
            } label: {
                HStack(spacing: 10) {
                    if busy { ProgressView().tint(LoginLook.ink) }
                    Text(busy ? "Přihlašuji…" : "Přihlásit se")
                        .font(AppFont.body(18, weight: .semibold))
                    if !busy {
                        Image(systemName: "arrow.right")
                            .font(.system(size: 15, weight: .bold))
                    }
                }
                .foregroundStyle(LoginLook.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(.white, in: Capsule())
                .shadow(color: LoginLook.ice.opacity(canLogin ? 0.35 : 0), radius: 18, y: 6)
                .contentShape(Capsule())
            }
            .buttonStyle(PressScale())
            .disabled(!canLogin)
            .opacity(canLogin || busy ? 1 : 0.35)
            .animation(.snappy, value: canLogin)
            .padding(.top, 4)
        }
        .animation(.snappy(duration: 0.2), value: focus)
        .animation(.snappy, value: error)
    }

    @ViewBuilder private var registerLink: some View {
        if let register = URL(string: account.serverURL + "/register") {
            Link(destination: register) {
                HStack(spacing: 4) {
                    Text("Nemáš účet?").foregroundStyle(.white.opacity(0.5))
                    Text("Zaregistruj se").foregroundStyle(LoginLook.ice).bold()
                }
                .font(.subheadline)
            }
        }
    }

    // MARK: - Akce

    private func login() async {
        busy = true
        error = nil
        defer { busy = false }
        do {
            try await account.login(server: server, identity: identity.trimmingCharacters(in: .whitespaces), password: password)
            password = ""
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func appleCompleted(_ result: Result<ASAuthorization, Error>) async {
        switch result {
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                  let tokenData = credential.identityToken,
                  let idToken = String(data: tokenData, encoding: .utf8) else {
                error = "Apple nevrátil přihlašovací token."
                return
            }
            let name = credential.fullName.map { PersonNameComponentsFormatter.localizedString(from: $0, style: .default) } ?? ""
            busy = true
            error = nil
            defer { busy = false }
            do {
                try await account.login(server: server, provider: .apple, idToken: idToken, name: name)
            } catch {
                self.error = error.localizedDescription
            }
        case .failure(let failure):
            if (failure as? ASAuthorizationError)?.code == .canceled { return }
            error = "Přihlášení přes Apple se nepodařilo. \(failure.localizedDescription)"
        }
    }
}

/// Barvy přihlášení: noční modrá s ledovými kruhy a chromem.
private enum LoginLook {
    static let ice = Color(red: 0.565, green: 0.761, blue: 0.957)
    static let navy = Color(red: 0.024, green: 0.063, blue: 0.118)
    static let deep = Color(red: 0.004, green: 0.016, blue: 0.031)
    static let edge = Color(red: 0.039, green: 0.329, blue: 0.659)
    static let steel = Color(red: 0.341, green: 0.439, blue: 0.541)
    static let ink = Color(red: 0.031, green: 0.043, blue: 0.067)
}

private extension View {
    /// Postupné odhalení po otevření obrazovky. Se sníženým pohybem jen prolnutí.
    func reveal(_ shown: Bool, delay: Double, reduceMotion: Bool) -> some View {
        self
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 20)
            .animation(.spring(duration: 0.6, bounce: 0.15).delay(delay), value: shown)
    }
}

/// Pozadí: tma uprostřed, modrá k okrajům a tenké kruhy, které se pomalu rozbíhají od loga.
private struct LoginBackdrop: View {
    var center: CGPoint?
    var reduceMotion: Bool

    var body: some View {
        GeometryReader { geo in
            let origin = geo.frame(in: .global).origin
            let fallback = CGPoint(x: geo.size.width / 2, y: geo.size.height * 0.48)
            let point = center.map { CGPoint(x: $0.x - origin.x, y: $0.y - origin.y) } ?? fallback
            let reach = hypot(geo.size.width, geo.size.height)
            ZStack {
                LoginLook.deep
                RadialGradient(
                    stops: [
                        .init(color: LoginLook.deep, location: 0),
                        .init(color: LoginLook.navy, location: 0.5),
                        .init(color: LoginLook.edge, location: 1),
                    ],
                    center: UnitPoint(x: point.x / max(geo.size.width, 1), y: point.y / max(geo.size.height, 1)),
                    startRadius: 0,
                    endRadius: reach * 0.58
                )
                TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { timeline in
                    Canvas { context, size in
                        let scale = size.width / 248
                        let step = 6.6 * scale
                        let inner = 48 * scale
                        let cycle = step * 3
                        let time = timeline.date.timeIntervalSinceReferenceDate
                        let phase = reduceMotion ? 0 : CGFloat((time * 5).truncatingRemainder(dividingBy: Double(cycle)))
                        let opacities: [Double] = [0.14, 0.165, 0.19]
                        var index = 0
                        var radius = inner - cycle + phase
                        while radius < reach {
                            defer { radius += step; index += 1 }
                            guard radius > inner * 0.6 else { continue }
                            let fadeIn = min(1, (radius - inner * 0.6) / (inner * 0.6))
                            let rect = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
                            context.stroke(
                                Path(ellipseIn: rect),
                                with: .color(LoginLook.ice.opacity(opacities[index % 3] * fadeIn)),
                                lineWidth: 0.65 * scale
                            )
                        }
                    }
                }
                RadialGradient(colors: [LoginLook.ice.opacity(0.16), .clear], center: UnitPoint(x: point.x / max(geo.size.width, 1), y: point.y / max(geo.size.height, 1)), startRadius: 0, endRadius: 140)
            }
            .animation(.spring(duration: 0.55, bounce: 0.18), value: center)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// Logo Dartiqo v chromu: „D“ se šipkou, přes které občas přejede odlesk.
private struct ChromeMark: View {
    var shimmer: Bool
    @State private var sweep = false

    private static let chrome = LinearGradient(
        stops: [
            .init(color: .white, location: 0),
            .init(color: Color(red: 0.643, green: 0.769, blue: 0.890), location: 0.30),
            .init(color: Color(red: 0.149, green: 0.235, blue: 0.325), location: 0.49),
            .init(color: Color(red: 0.843, green: 0.929, blue: 1), location: 0.66),
            .init(color: Color(red: 0.322, green: 0.443, blue: 0.557), location: 1),
        ],
        startPoint: .topLeading,
        endPoint: UnitPoint(x: 0.8, y: 1)
    )

    var body: some View {
        GeometryReader { geo in
            let line = geo.size.width / 144
            ZStack {
                MarkShape(part: .letter).fill(Self.chrome)
                MarkShape(part: .letter).stroke(Color(red: 0.831, green: 0.898, blue: 0.969), lineWidth: 1.1 * line)
                MarkShape(part: .dart).fill(Self.chrome)
                MarkShape(part: .dart).stroke(Color(red: 0.780, green: 0.871, blue: 0.949), lineWidth: 0.6 * line)
                LinearGradient(colors: [.clear, .white.opacity(0.75), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: geo.size.width * 0.35)
                    .rotationEffect(.degrees(20))
                    .offset(x: sweep ? geo.size.width * 1.4 : -geo.size.width * 1.4)
                    .blendMode(.plusLighter)
                    .mask { MarkShape(part: .whole) }
            }
        }
        .aspectRatio(144 / 100, contentMode: .fit)
        .shadow(color: LoginLook.ice.opacity(0.35), radius: 26)
        .onChange(of: shimmer, initial: true) { _, on in
            guard on else { return }
            withAnimation(.easeInOut(duration: 2.4).delay(0.8).repeatForever(autoreverses: false)) { sweep = true }
        }
    }
}

/// Tvar loga ve výřezu 144 × 100 bodů, přepočtený na velikost rámečku.
private struct MarkShape: Shape {
    enum Part { case letter, dart, whole }
    var part: Part

    func path(in rect: CGRect) -> Path {
        var path = Path()
        if part != .dart {
            path.move(to: CGPoint(x: 22, y: 8))
            path.addLine(to: CGPoint(x: 70, y: 8))
            path.addCurve(to: CGPoint(x: 70, y: 108), control1: CGPoint(x: 155, y: 8), control2: CGPoint(x: 155, y: 108))
            path.addLine(to: CGPoint(x: 0, y: 108))
            path.addLine(to: CGPoint(x: 13, y: 84))
            path.addLine(to: CGPoint(x: 64, y: 84))
            path.addCurve(to: CGPoint(x: 67, y: 32), control1: CGPoint(x: 113, y: 84), control2: CGPoint(x: 118, y: 32))
            path.addLine(to: CGPoint(x: 39, y: 32))
            path.addLine(to: CGPoint(x: 21, y: 69))
            path.addLine(to: CGPoint(x: 0, y: 69))
            path.closeSubpath()
        }
        if part != .letter {
            path.move(to: CGPoint(x: 30, y: 61))
            path.addLine(to: CGPoint(x: 144, y: 40))
            path.addLine(to: CGPoint(x: 95, y: 73))
            path.addLine(to: CGPoint(x: 94, y: 54))
            path.closeSubpath()
        }
        let transform = CGAffineTransform(translationX: rect.minX, y: rect.minY)
            .scaledBy(x: rect.width / 144, y: rect.height / 100)
            .translatedBy(x: 0, y: -8)
        return path.applying(transform)
    }
}

/// Samostatné pole s ikonou. Při psaní se ikona i okraj zbarví do ledově modré.
private struct FieldRow<Content: View>: View {
    var icon: String
    var focused: Bool
    @ViewBuilder var content: Content

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(focused ? LoginLook.ice : .white.opacity(0.4))
                .frame(width: 22)
            content
                .font(AppFont.body(17))
                .foregroundStyle(.white)
                .tint(LoginLook.ice)
        }
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .frame(height: 52)
        .background(.white.opacity(focused ? 0.09 : 0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(focused ? LoginLook.ice.opacity(0.85) : LoginLook.steel.opacity(0.5), lineWidth: focused ? 1.5 : 1)
        )
    }
}

private struct PressScale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

/// Adresa serveru. Výchozí hodnotu bere z účtu, upravená platí pro další přihlášení.
private struct ServerSheet: View {
    @Binding var server: String
    var defaultServer: String
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                FieldRow(icon: "server.rack", focused: focused) {
                    TextField("", text: $server, prompt: Text(defaultServer).foregroundStyle(.white.opacity(0.35)))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                        .focused($focused)
                        .submitLabel(.done)
                        .onSubmit { dismiss() }
                }
                Label {
                    Text("Telefon ve stejné Wi-Fi najde Mac s XAMPPem sám. Adresu měň jen když chceš jiný server, třeba https://dartiqo.cz.")
                } icon: {
                    Image(systemName: "info.circle")
                }
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.55))
                if server != defaultServer {
                    Button("Obnovit výchozí") { server = defaultServer }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(LoginLook.ice)
                }
                Spacer()
            }
            .padding(20)
            .navigationTitle("Server")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Hotovo") { dismiss() }
                        .tint(LoginLook.ice)
                }
            }
        }
        .presentationDetents([.medium])
        .presentationBackground(LoginLook.navy)
        .environment(\.colorScheme, .dark)
    }
}

/// Barevné „G“ podle Google brand guidelines, kreslené bez externího assetu.
private struct GoogleMark: View {
    private let segments: [(Color, CGFloat, CGFloat)] = [
        (Color(red: 0.26, green: 0.52, blue: 0.96), 0.0, 0.13),
        (Color(red: 0.20, green: 0.66, blue: 0.33), 0.13, 0.38),
        (Color(red: 0.98, green: 0.74, blue: 0.02), 0.38, 0.6),
        (Color(red: 0.92, green: 0.26, blue: 0.21), 0.6, 0.875)
    ]

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let line = size * 0.22
            ZStack {
                ForEach(segments.indices, id: \.self) { index in
                    let segment = segments[index]
                    Circle()
                        .trim(from: segment.1, to: segment.2)
                        .stroke(segment.0, style: StrokeStyle(lineWidth: line))
                }
                Rectangle()
                    .fill(segments[0].0)
                    .frame(width: size / 2, height: line)
                    .offset(x: size / 4)
            }
            .padding(line / 2)
            .frame(width: size, height: size)
        }
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview {
    LoginView().dartiqoPreview(PreviewSupport.store(activeMatch: false))
}
#endif
