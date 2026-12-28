import AuthenticationServices
import SwiftUI

/// Přihlášení k webovému účtu Dartiqo, registrace, nebo vstup bez účtu na místní profil.
/// Otevírá se z úvodní obrazovky: „Začít“ nabídne vytvoření účtu, „Přihlásit se“ formulář.
struct AuthenticationSheet: View {
    enum Mode: String, Identifiable {
        case getStarted, signIn
        var id: String { rawValue }
    }

    @ObservedObject private var account = DartiqoAccount.shared
    @Environment(\.dismiss) private var dismiss
    @State private var mode: Mode
    @State private var detent: PresentationDetent
    @State private var identity = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var server = ""
    @State private var showServer = false
    @State private var confirmGuest = false
    @State private var busy = false
    @State private var error: String?
    @FocusState private var focus: Field?

    private enum Field { case identity, password }

    /// Poloviční výška by na iPadu na šířku uřízla spodní řádek s přihlášením.
    private static let half: PresentationDetent = WideLayout.usesColumns ? .height(510) : .medium

    init(mode: Mode) {
        _mode = State(initialValue: mode)
        _detent = State(initialValue: mode == .signIn ? .large : Self.half)
    }

    private var canLogin: Bool {
        !busy && !identity.trimmingCharacters(in: .whitespaces).isEmpty && !password.isEmpty
    }

    private var registerURL: URL? { URL(string: account.serverURL + "/register") }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header
                    socialButtons
                    if mode == .signIn {
                        divider
                        form
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    } else {
                        getStartedOptions
                            .transition(.opacity)
                    }
                    footer
                }
                .padding(.horizontal, 22)
                .padding(.top, 4)
                .padding(.bottom, 24)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showServer = true } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Nastavení serveru")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("Zavřít")
                }
            }
            .tint(.white)
        }
        .presentationDetents([Self.half, .large], selection: $detent)
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(36)
        .presentationBackground { sheetBackground }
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
            let found = await account.adoptLocalServer(preferred: server)
            if !showServer { server = found }
        }
    }

    private func switchMode(to newMode: Mode) {
        focus = nil
        error = nil
        withAnimation(.spring(duration: 0.45, bounce: 0.15)) {
            mode = newMode
            detent = newMode == .signIn ? .large : Self.half
        }
    }

    // MARK: - Části

    private var sheetBackground: some View {
        ZStack {
            LinearGradient(colors: [WelcomePalette.panel, WelcomePalette.oled], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [WelcomePalette.glow.opacity(0.14), .clear], center: .topLeading, startRadius: 0, endRadius: 380)
            RadialGradient(colors: [WelcomePalette.glow.opacity(0.08), .clear], center: .bottomTrailing, startRadius: 0, endRadius: 320)
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            Text(mode == .signIn ? "Přihlášení" : "Vytvoř si účet")
                .font(.system(size: 28, weight: .bold))
                .contentTransition(.opacity)
            Text(mode == .signIn
                 ? "Vítej zpátky u terče."
                 : "Skóre, průměry a\u{00A0}zápasy s\u{00A0}kámoši. Na mobilu i\u{00A0}na\u{00A0}webu.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.opacity)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .padding(.bottom, 6)
    }

    private var socialButtons: some View {
        VStack(spacing: 10) {
            SignInWithAppleButton(mode == .signIn ? .signIn : .continue) { request in
                request.requestedScopes = [.fullName, .email]
            } onCompletion: { result in
                Task { await appleCompleted(result) }
            }
            .signInWithAppleButtonStyle(.white)
            .frame(height: 52)
            .clipShape(Capsule())
            .disabled(busy)
            .id(mode)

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
                .frame(height: 52)
                .background(.white.opacity(0.06), in: Capsule())
                .overlay(Capsule().strokeBorder(.white.opacity(0.18), lineWidth: 1))
                .contentShape(Capsule())
            }
            .buttonStyle(WelcomePressStyle())
            .disabled(busy)

            if mode == .getStarted, let error {
                ErrorNote(text: error)
            }
        }
    }

    private var getStartedOptions: some View {
        VStack(spacing: 10) {
            if let registerURL {
                Link(destination: registerURL) {
                    HStack(spacing: 10) {
                        Image(systemName: "envelope.fill")
                        Text("Zaregistrovat se e-mailem")
                    }
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(.white.opacity(0.06), in: Capsule())
                    .overlay(Capsule().strokeBorder(.white.opacity(0.18), lineWidth: 1))
                }
                .buttonStyle(WelcomePressStyle())
            }
            Button {
                confirmGuest = true
            } label: {
                HStack(spacing: 6) {
                    Text("Hrát bez účtu")
                    Image(systemName: "arrow.right").font(.subheadline.weight(.bold))
                }
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(WelcomePalette.glow)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
            }
            .buttonStyle(WelcomePressStyle())
            .disabled(busy)
        }
    }

    private var divider: some View {
        HStack(spacing: 12) {
            Rectangle().fill(.white.opacity(0.12)).frame(height: 1)
            Text("nebo e-mailem")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.45))
                .textCase(.uppercase)
                .tracking(0.8)
                .fixedSize()
            Rectangle().fill(.white.opacity(0.12)).frame(height: 1)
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
                ErrorNote(text: error)
            }

            Button {
                focus = nil
                Task { await login() }
            } label: {
                HStack(spacing: 10) {
                    if busy { ProgressView().tint(WelcomePalette.ink) }
                    Text(busy ? "Přihlašuji…" : "Přihlásit se")
                        .font(.system(size: 18, weight: .semibold))
                    if !busy {
                        Image(systemName: "arrow.right")
                            .font(.system(size: 15, weight: .bold))
                    }
                }
                .foregroundStyle(WelcomePalette.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(WelcomePalette.glow, in: Capsule())
                .shadow(color: WelcomePalette.glow.opacity(canLogin ? 0.35 : 0), radius: 20, y: 6)
                .contentShape(Capsule())
            }
            .buttonStyle(WelcomePressStyle())
            .disabled(!canLogin)
            .opacity(canLogin || busy ? 1 : 0.35)
            .animation(.snappy, value: canLogin)
            .padding(.top, 4)
        }
        .animation(.snappy(duration: 0.2), value: focus)
        .animation(.snappy, value: error)
    }

    @ViewBuilder private var footer: some View {
        VStack(spacing: 12) {
            if mode == .getStarted {
                Button { switchMode(to: .signIn) } label: {
                    HStack(spacing: 4) {
                        Text("Už máš účet?").foregroundStyle(.white.opacity(0.5))
                        Text("Přihlas se").foregroundStyle(WelcomePalette.glow).bold()
                    }
                    .font(.subheadline)
                }
            } else {
                Button { switchMode(to: .getStarted) } label: {
                    HStack(spacing: 4) {
                        Text("Nemáš účet?").foregroundStyle(.white.opacity(0.5))
                        Text("Vytvoř si ho").foregroundStyle(WelcomePalette.glow).bold()
                    }
                    .font(.subheadline)
                }
            }
        }
        .buttonStyle(.plain)
        .padding(.top, 6)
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

private struct ErrorNote: View {
    var text: String

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.circle.fill")
            Text(text).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .font(.footnote.weight(.medium))
        .foregroundStyle(Color(red: 1, green: 0.55, blue: 0.52))
        .padding(12)
        .background(Color(red: 1, green: 0.3, blue: 0.28).opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .transition(.opacity.combined(with: .move(edge: .top)))
    }
}

/// Samostatné pole s ikonou. Při psaní se ikona i okraj zbarví do značkové žluté.
private struct FieldRow<Content: View>: View {
    var icon: String
    var focused: Bool
    @ViewBuilder var content: Content

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(focused ? WelcomePalette.glow : .white.opacity(0.4))
                .frame(width: 22)
            content
                .font(.system(size: 17))
                .foregroundStyle(.white)
                .tint(WelcomePalette.glow)
        }
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .frame(height: 54)
        .background(.white.opacity(focused ? 0.09 : 0.05), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(focused ? WelcomePalette.glow.opacity(0.85) : .white.opacity(0.12), lineWidth: focused ? 1.5 : 1)
        )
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
                        .foregroundStyle(WelcomePalette.glow)
                }
                Spacer()
            }
            .padding(20)
            .navigationTitle("Server")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Hotovo") { dismiss() }
                        .tint(WelcomePalette.glow)
                }
            }
        }
        .presentationDetents([.medium])
        .presentationBackground(WelcomePalette.panel)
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
