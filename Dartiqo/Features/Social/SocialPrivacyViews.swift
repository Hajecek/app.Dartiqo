import SwiftUI

// MARK: - Výběr publika

/// Tři karty publika (Všichni hráči, Kamarádi, Jen já). Žlutý rámeček
/// přejede na vybranou kartu, ikona v ní poskočí.
struct SocialAudienceOptions: View {
    @Binding var selection: SocialAudience

    @Namespace private var ring
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 8) {
            ForEach(SocialAudience.allCases) { audience in
                card(audience)
            }
        }
        .sensoryFeedback(.selection, trigger: selection)
    }

    private func card(_ audience: SocialAudience) -> some View {
        let on = selection == audience
        return Button {
            withAnimation(reduceMotion ? nil : .spring(response: 0.38, dampingFraction: 0.8)) { selection = audience }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: audience.icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(on ? .black : .white.opacity(0.8))
                    .frame(width: 42, height: 42)
                    .background(on ? Theme.brand : .white.opacity(0.08), in: Circle())
                    .symbolEffect(.bounce, value: on)
                VStack(alignment: .leading, spacing: 2) {
                    Text(audience.title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                    Text(audience.detail)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.5))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(on ? Theme.brand : .white.opacity(0.2))
                    .contentTransition(.symbolEffect(.replace))
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(.white.opacity(on ? 0.07 : 0.04))
            }
            .overlay {
                if on {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Theme.brand, lineWidth: 1.5)
                        .matchedGeometryEffect(id: "ring", in: ring)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(SocialTileStyle())
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Kdo smí komentovat: tři díly, žlutý jezdec přejede na vybraný.
struct SocialCommentPolicyPicker: View {
    @Binding var selection: SocialCommentPolicy

    @Namespace private var slider
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 4) {
            ForEach(SocialCommentPolicy.allCases) { policy in
                let on = selection == policy
                Button {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.82)) { selection = policy }
                } label: {
                    Label(policy.title, systemImage: policy.icon)
                        .labelStyle(.titleAndIcon)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(on ? .black : .white.opacity(0.75))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background {
                            if on {
                                Capsule()
                                    .fill(Theme.brand)
                                    .matchedGeometryEffect(id: "slider", in: slider)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(4)
        .background(.white.opacity(0.06), in: Capsule())
        .sensoryFeedback(.selection, trigger: selection)
    }
}

// MARK: - Panel „Kdo příspěvek uvidí“

/// Panel zespodu: publikum, komentáře a v composeru i „použít příště“.
/// Stejný panel mění soukromí už přidaného příspěvku (z menu ⋯).
struct SocialAudienceSheet: View {
    var title = "Kdo příspěvek uvidí"
    var confirm = "Hotovo"
    /// Ukázat přepínač „Použít i pro další příspěvky“ (jen v composeru).
    var offersDefault = false
    var onDone: (SocialAudience, SocialCommentPolicy, _ remember: Bool) -> Void

    @State private var audience: SocialAudience
    @State private var comments: SocialCommentPolicy
    @State private var remember = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(audience: SocialAudience, comments: SocialCommentPolicy, title: String = "Kdo příspěvek uvidí", confirm: String = "Hotovo", offersDefault: Bool = false, onDone: @escaping (SocialAudience, SocialCommentPolicy, Bool) -> Void) {
        _audience = State(initialValue: audience)
        _comments = State(initialValue: comments)
        self.title = title
        self.confirm = confirm
        self.offersDefault = offersDefault
        self.onDone = onDone
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(title)
                    .font(.system(size: 22, weight: .heavy))
                    .foregroundStyle(.white)
                    .padding(.top, 22)
                SocialAudienceOptions(selection: $audience)
                // Příspěvek „Jen já“ nikdo jiný nevidí, komentáře tam nedávají smysl.
                if audience != .me {
                    VStack(alignment: .leading, spacing: 8) {
                        sectionTitle("Kdo může komentovat")
                        SocialCommentPolicyPicker(selection: $comments)
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
                if offersDefault {
                    Toggle(isOn: $remember) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Použít i pro další příspěvky")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white)
                            Text("Uloží se jako výchozí v nastavení soukromí.")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                    }
                    .tint(Theme.brand)
                    .padding(12)
                    .background(.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                Button {
                    onDone(audience, audience == .me ? .off : comments, remember)
                    dismiss()
                } label: {
                    Text(confirm)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Theme.brand, in: Capsule())
                }
                .buttonStyle(SocialTileStyle())
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
            .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.86), value: audience == .me)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color(white: 0.07))
        .presentationDetents([.height(offersDefault ? 600 : 520), .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color(white: 0.07))
        .preferredColorScheme(.dark)
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .heavy))
            .kerning(0.6)
            .textCase(.uppercase)
            .foregroundStyle(.white.opacity(0.5))
    }
}

/// Štítek u jména v composeru: komu příspěvek půjde. Klepnutí otevře panel.
struct SocialAudiencePill: View {
    var audience: SocialAudience
    var comments: SocialCommentPolicy
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: audience.icon)
                    .contentTransition(.symbolEffect(.replace))
                Text(audience.title)
                    .contentTransition(.interpolate)
                if comments == .off && audience != .me {
                    Image(systemName: "bubble.left.and.exclamationmark.bubble.right.fill")
                        .font(.system(size: 9, weight: .bold))
                        .transition(.scale.combined(with: .opacity))
                }
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .heavy))
                    .opacity(0.8)
            }
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(Theme.brand)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Theme.brand.opacity(0.14), in: Capsule())
            .overlay(Capsule().strokeBorder(Theme.brand.opacity(0.35), lineWidth: 1))
            .fixedSize()
            .contentShape(Capsule())
        }
        .buttonStyle(SocialTileStyle())
        .animation(.snappy, value: audience)
        .animation(.snappy, value: comments)
        .accessibilityLabel("Publikum: \(audience.title), komentovat: \(comments.title). Změnit")
    }
}

// MARK: - Nastavení soukromí

/// Soukromí na Social: soukromý profil, výchozí publikum a komentáře, sdílení mých příspěvků.
/// Každá změna se hned uloží, nahoře na chvíli naskočí „Uloženo“.
struct SocialPrivacySettingsView: View {
    @ObservedObject private var account = DartiqoAccount.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var settings = SocialPrivacySettings.standard
    @State private var loaded = false
    @State private var failure: String?
    @State private var savedTick = 0
    @State private var showSaved = false
    @State private var savingProfile = false
    @State private var pulse = false

    private var privateProfile: Binding<Bool> {
        Binding(get: { settings.privateProfile ?? false }, set: { value in
            settings.privateProfile = value
            Task { await saveProfile(value) }
        })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                hero
                if !loaded {
                    ProgressView().tint(.white).frame(maxWidth: .infinity).padding(.top, 30)
                } else {
                    group(title: "Profil") {
                        Toggle(isOn: privateProfile) {
                            row(icon: "lock.fill", title: "Soukromý profil", detail: "Tvůj profil a příspěvky uvidí jen kamarádi, i ty pro všechny.")
                        }
                        .tint(Theme.brand)
                        .disabled(savingProfile)
                    }
                    group(title: "Nové příspěvky ve výchozím stavu uvidí") {
                        SocialAudienceOptions(selection: $settings.audience)
                    }
                    group(title: "Kdo může komentovat") {
                        SocialCommentPolicyPicker(selection: $settings.comments)
                        Text("Platí pro nové příspěvky. U každého příspěvku to jde změnit v ⋯.")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    group(title: "Sdílení") {
                        Toggle(isOn: $settings.reposts) {
                            row(icon: "arrow.2.squarepath", title: "Ostatní můžou sdílet mé příspěvky", detail: "Jen příspěvky pro všechny hráče. Ty pro kamarády se sdílet nedají nikdy.")
                        }
                        .tint(Theme.brand)
                    }
                    group(title: "Zprávy") {
                        Toggle(isOn: $settings.showsActivity) {
                            row(icon: "clock.fill", title: "Ukazovat, kdy jsem aktivní", detail: "Vidí to jen hráči, se kterými si píšeš. Když to vypneš, neuvidíš to ani u ostatních.")
                        }
                        .tint(Theme.brand)
                    }
                }
                if let failure {
                    Label(failure, systemImage: "exclamationmark.triangle.fill")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.orange)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 40)
            .readableWidth()
        }
        .background { SettingsPageGlow() }
        .overlay(alignment: .bottom) {
            if showSaved {
                Label("Uloženo", systemImage: "checkmark.circle.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Theme.brand, in: Capsule())
                    .shadow(color: .black.opacity(0.3), radius: 10, y: 4)
                    .padding(.bottom, 20)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .navigationTitle("Soukromí")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .preferredColorScheme(.dark)
        .sensoryFeedback(.success, trigger: savedTick)
        .task { await load() }
        // Změny publika, komentářů, sdílení a aktivity se uloží chvíli po posledním klepnutí.
        .task(id: [settings.audience.rawValue, settings.comments.rawValue, String(settings.reposts), String(settings.showsActivity)]) {
            guard loaded else { return }
            try? await Task.sleep(for: .milliseconds(450))
            guard !Task.isCancelled else { return }
            await save()
        }
        // Pulz má vlastní .animation u záře, withAnimation by rozhýbal celé rozložení.
        .onAppear { if !reduceMotion { pulse = true } }
    }

    /// Nahoře štít, kolem kterého pulzuje záře, a věta, kdo co uvidí.
    private var hero: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Theme.brand.opacity(0.18))
                    .frame(width: 66, height: 66)
                    .scaleEffect(pulse ? 1.18 : 0.94)
                    .opacity(pulse ? 0.4 : 0.9)
                    .animation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true), value: pulse)
                Circle()
                    .fill(Theme.brand)
                    .frame(width: 54, height: 54)
                Image(systemName: (settings.privateProfile ?? false) ? "lock.shield.fill" : "shield.lefthalf.filled")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.black)
                    .contentTransition(.symbolEffect(.replace))
            }
            .frame(width: 70, height: 70)
            VStack(alignment: .leading, spacing: 4) {
                Text((settings.privateProfile ?? false) ? "Soukromý profil" : "Veřejný profil")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(.white)
                    .contentTransition(.opacity)
                Text(summary)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.opacity)
            }
        }
        .padding(.top, 12)
        .animation(.snappy, value: settings)
    }

    private var summary: String {
        let who = switch settings.audience {
        case .everyone: (settings.privateProfile ?? false) ? "kamarádi" : "všichni hráči"
        case .friends: "kamarádi"
        case .me: "jen ty"
        }
        let comment = switch settings.comments {
        case .everyone: "komentovat může každý"
        case .friends: "komentují kamarádi"
        case .off: "komentáře jsou vypnuté"
        }
        return "Nové příspěvky uvidí \(who), \(comment)."
    }

    private func group<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 12, weight: .heavy))
                .kerning(0.6)
                .textCase(.uppercase)
                .foregroundStyle(.white.opacity(0.5))
            VStack(alignment: .leading, spacing: 10) { content() }
                .padding(12)
                .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(.white.opacity(0.07)))
        }
    }

    private func row(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.brand)
                .frame(width: 34, height: 34)
                .background(Theme.brand.opacity(0.14), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                Text(detail)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func load() async {
        guard let api = SocialAPI() else {
            failure = "Přihlas se k účtu Dartiqo."
            loaded = true
            return
        }
        do {
            settings = try await api.privacySettings()
        } catch {
            failure = error.localizedDescription
        }
        // Až po načtení, jinak by první nastavení hodnot spustilo ukládání.
        try? await Task.sleep(for: .milliseconds(50))
        withAnimation(.snappy) { loaded = true }
    }

    private func save() async {
        guard let api = SocialAPI() else { return }
        do {
            let saved = try await api.savePrivacySettings(settings)
            settings.privateProfile = saved.privateProfile ?? settings.privateProfile
            failure = nil
            flashSaved()
        } catch {
            failure = error.localizedDescription
        }
    }

    /// Soukromý profil patří k účtu Dartiqo, ukládá se přes profil.
    private func saveProfile(_ value: Bool) async {
        guard let api = account.api else { return }
        savingProfile = true
        defer { savingProfile = false }
        do {
            _ = try await api.updateProfile(privateProfile: value)
            failure = nil
            flashSaved()
        } catch {
            settings.privateProfile = !value
            failure = error.localizedDescription
        }
    }

    private func flashSaved() {
        savedTick += 1
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { showSaved = true }
        let tick = savedTick
        Task {
            try? await Task.sleep(for: .seconds(1.4))
            guard tick == savedTick else { return }
            withAnimation(.easeOut(duration: 0.25)) { showSaved = false }
        }
    }
}
