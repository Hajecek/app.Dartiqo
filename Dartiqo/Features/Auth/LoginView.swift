import AuthenticationServices
import SwiftUI

/// Přihlášení k webovému účtu Dartiqo, nebo vstup bez účtu na místní profil.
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
    @FocusState private var focus: Field?

    private enum Field { case identity, password }

    private var canLogin: Bool {
        !busy && !identity.trimmingCharacters(in: .whitespaces).isEmpty && !password.isEmpty
    }

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 0) {
                    topBar
                    Spacer(minLength: max(72, geo.size.height * 0.15))
                    header
                        .reveal(appeared, delay: 0.05, reduceMotion: reduceMotion)
                    Spacer(minLength: 20)
                    card
                        .reveal(appeared, delay: 0.15, reduceMotion: reduceMotion)
                    Spacer(minLength: 16)
                    footer
                        .reveal(appeared, delay: 0.25, reduceMotion: reduceMotion)
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 12)
                .frame(maxWidth: 460)
                .frame(maxWidth: .infinity, minHeight: geo.size.height)
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollBounceBehavior(.basedOnSize)
            .background { background(size: geo.size) }
        }
        .background(Color.black.ignoresSafeArea())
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

    /// Terč se šipkami přes horní část obrazovky, dole se rozpouští do černé.
    /// Po otevření pomalu dojede z mírného přiblížení (bez něj, když je snížený pohyb).
    private func background(size: CGSize) -> some View {
        let heroHeight = max(size.height * 0.56, 400)
        return ZStack(alignment: .top) {
            Color.black
            Image("LoginBackground")
                .resizable()
                .scaledToFill()
                .frame(width: size.width, height: heroHeight, alignment: .top)
                .scaleEffect(appeared || reduceMotion ? 1 : 1.08, anchor: .top)
                .animation(.easeOut(duration: 1.6), value: appeared)
                .clipped()
                .mask {
                    LinearGradient(
                        stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.55), .init(color: .clear, location: 1)],
                        startPoint: .top, endPoint: .bottom
                    )
                }
                .opacity(appeared ? 1 : 0)
                .animation(.easeOut(duration: 0.8), value: appeared)
            LinearGradient(colors: [.black.opacity(0.55), .clear], startPoint: .top, endPoint: .center)
                .frame(height: 160)
            RadialGradient(colors: [Theme.brand.opacity(0.08), .clear], center: UnitPoint(x: 0.5, y: 1), startRadius: 0, endRadius: 420)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var topBar: some View {
        HStack {
            HStack(spacing: 8) {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 26, height: 26)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text("Dartiqo")
                    .font(AppFont.body(16, weight: .bold))
                    .foregroundStyle(.white)
            }
            .padding(.leading, 5)
            .padding(.trailing, 12)
            .frame(height: 36)
            .glassEffect(.regular, in: Capsule())
            .accessibilityElement(children: .combine)
            Spacer()
            Button { showServer = true } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.8))
                    .frame(width: 36, height: 36)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: Circle())
            .accessibilityLabel("Nastavení serveru")
        }
        .padding(.top, 8)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Každá šipka\n\(Text("se počítá.").foregroundStyle(Theme.brand))")
                .font(AppFont.display(38, weight: .heavy))
                .foregroundStyle(.white)
                .lineSpacing(-2)
                .tracking(-0.8)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text("Statistiky, přátelé a živé zápasy na\u{00A0}mobilu i\u{00A0}na\u{00A0}webu.")
                .font(AppFont.body(16))
                .foregroundStyle(.white.opacity(0.62))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .shadow(color: .black.opacity(0.6), radius: 18)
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
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color(white: 0.07).opacity(0.72))
        }
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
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
                .background(.white.opacity(0.08), in: Capsule())
                .overlay(Capsule().strokeBorder(.white.opacity(0.12), lineWidth: 1))
                .contentShape(Capsule())
            }
            .buttonStyle(PressScale())
            .disabled(busy)
        }
    }

    private var divider: some View {
        HStack(spacing: 12) {
            Rectangle().fill(.white.opacity(0.1)).frame(height: 1)
            Text("nebo e-mailem")
                .font(AppFont.caption(12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.4))
                .textCase(.uppercase)
                .tracking(0.8)
                .fixedSize()
            Rectangle().fill(.white.opacity(0.1)).frame(height: 1)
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
                    if busy { ProgressView().tint(.black) }
                    Text(busy ? "Přihlašuji…" : "Přihlásit se")
                        .font(AppFont.body(18, weight: .bold))
                    if !busy {
                        Image(systemName: "arrow.right")
                            .font(.system(size: 16, weight: .bold))
                    }
                }
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(Theme.brand, in: Capsule())
                .shadow(color: Theme.brand.opacity(canLogin ? 0.35 : 0), radius: 18, y: 6)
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

    private var footer: some View {
        VStack(spacing: 12) {
            Button {
                focus = nil
                confirmGuest = true
            } label: {
                HStack(spacing: 6) {
                    Text("Pokračovat bez účtu")
                    Image(systemName: "arrow.right")
                        .font(.subheadline.weight(.bold))
                }
                .font(AppFont.body(16, weight: .semibold))
                .foregroundStyle(.white.opacity(0.9))
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .contentShape(Capsule())
            }
            .buttonStyle(PressScale())
            .glassEffect(.regular.interactive(), in: Capsule())
            .disabled(busy)

            if let register = URL(string: account.serverURL + "/register") {
                Link(destination: register) {
                    HStack(spacing: 4) {
                        Text("Nemáš účet?").foregroundStyle(.white.opacity(0.5))
                        Text("Zaregistruj se").foregroundStyle(Theme.brand).bold()
                    }
                    .font(.subheadline)
                }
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

private extension View {
    /// Postupné odhalení po otevření obrazovky. Se sníženým pohybem jen prolnutí.
    func reveal(_ shown: Bool, delay: Double, reduceMotion: Bool) -> some View {
        self
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 20)
            .animation(.spring(duration: 0.6, bounce: 0.15).delay(delay), value: shown)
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
                .foregroundStyle(focused ? Theme.brand : .white.opacity(0.4))
                .frame(width: 22)
            content
                .font(AppFont.body(17))
                .foregroundStyle(.white)
                .tint(Theme.brand)
        }
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .frame(height: 52)
        .background(.white.opacity(focused ? 0.1 : 0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(focused ? Theme.brand.opacity(0.8) : .white.opacity(0.08), lineWidth: focused ? 1.5 : 1)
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
                        .foregroundStyle(Theme.brand)
                }
                Spacer()
            }
            .padding(20)
            .navigationTitle("Server")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Hotovo") { dismiss() }
                        .tint(Theme.brand)
                }
            }
        }
        .presentationDetents([.medium])
        .presentationBackground(Color(white: 0.07))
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
