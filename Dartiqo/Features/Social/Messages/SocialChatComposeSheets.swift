import SwiftUI

// MARK: - Menu „+“

/// Položka menu „+“. Ukazují se jen funkce, které opravdu fungují (žádná mrtvá tlačítka).
enum SocialChatComposeItem: String, Identifiable, CaseIterable {
    case media, invite
    case battle, duel, statistics, match, checkout, achievement, watch

    var id: String { rawValue }

    var title: String {
        switch self {
        case .media: "Fotka a video"
        case .invite: "Pozvat do lobby"
        case .battle: "Dart Battle"
        case .duel: "Daily Duel"
        case .statistics: "Statistiky"
        case .match: "Výsledek zápasu"
        case .checkout: "Checkout"
        case .achievement: "Achievement"
        case .watch: "Sledujme spolu"
        }
    }

    var subtitle: String {
        switch self {
        case .media: "Z galerie"
        case .invite: "Do otevřené lobby"
        case .battle: "Vyzvi na zápas"
        case .duel: "Denní výzva"
        case .statistics: "Tvoje čísla"
        case .match: "Dohraný zápas"
        case .checkout: "Cesta zavření"
        case .achievement: "Tvůj úspěch"
        case .watch: "Živý zápas a tipy"
        }
    }

    var icon: String {
        switch self {
        case .media: "photo.on.rectangle"
        case .invite: "door.left.hand.open"
        case .battle: "bolt.fill"
        case .duel: "target"
        case .statistics: "chart.bar.xaxis"
        case .match: "flag.checkered"
        case .checkout: "scope"
        case .achievement: "trophy.fill"
        case .watch: "tv.fill"
        }
    }

    var tint: Color {
        switch self {
        case .media: Theme.sky
        case .invite: Theme.opponent
        case .battle: Theme.challenge
        case .duel: Theme.gold
        case .statistics: Theme.sky
        case .match: Theme.positive
        case .checkout: Theme.brand
        case .achievement: Theme.gold
        case .watch: Theme.opponent
        }
    }

    static let classic: [SocialChatComposeItem] = [.media, .invite]
    static let dartiqo: [SocialChatComposeItem] = [.battle, .duel, .statistics, .match, .checkout, .achievement, .watch]
    /// Ve skupině jen to, co server do skupiny pustí (výzvy a duely jsou 1:1).
    static let groupClassic: [SocialChatComposeItem] = [.media]
    static let groupDartiqo: [SocialChatComposeItem] = [.statistics, .checkout, .watch]
}

/// Bottom sheet menu „+“: klasické zprávy a Dartiqo funkce zvlášť.
struct SocialChatComposeMenu: View {
    /// Skupinový chat: nabídka bez výzev 1:1.
    var group = false
    var onPick: (SocialChatComposeItem) -> Void
    var onClose: () -> Void
    @State private var picked = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                let classic = group ? SocialChatComposeItem.groupClassic : SocialChatComposeItem.classic
                section("Zprávy", items: classic, offset: 0)
                section("Dartiqo", items: group ? SocialChatComposeItem.groupDartiqo : SocialChatComposeItem.dartiqo, offset: classic.count)
                Text("Hlasovou zprávu nahraješ podržením mikrofonu. Checkout spočítá i zpráva „@dartiqo checkout 121“.")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.45))
            }
            .padding(20)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color(white: 0.06))
        .preferredColorScheme(.dark)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color(white: 0.06))
        .sensoryFeedback(.selection, trigger: picked)
        .onAppear { appeared = true }
    }

    private func section(_ title: String, items: [SocialChatComposeItem], offset: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(.caption.weight(.heavy))
                .tracking(1.2)
                .foregroundStyle(.white.opacity(0.5))
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(Array(items.enumerated()), id: \.element) { index, item in
                    Button {
                        picked += 1
                        onPick(item)
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: item.icon)
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(item == .checkout ? .black : .white)
                                .frame(width: 48, height: 48)
                                .background(item.tint.opacity(item == .checkout ? 1 : 0.85), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            Text(item.title)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Text(item.subtitle)
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.5))
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(SocialTileStyle())
                    .scaleEffect(appeared || reduceMotion ? 1 : 0.85)
                    .opacity(appeared || reduceMotion ? 1 : 0)
                    .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.75).delay(Double(index + offset) * 0.03), value: appeared)
                    .accessibilityLabel("\(item.title), \(item.subtitle)")
                }
            }
        }
    }
}

// MARK: - Dart Battle

/// Nová výzva: pravidla, teď nebo naplánovat, vzkaz.
struct SocialChatBattleSheet: View {
    let other: SocialAuthor
    var onSend: (SocialBattleDraft, String) async -> String?
    var onClose: () -> Void

    @State private var rules = SocialBattleRules(startingScore: 501, outRule: "double", legsToWin: 3, setsToWin: 1, format: "firstTo")
    @State private var scheduled = false
    @State private var date = Date.now.addingTimeInterval(3600)
    @State private var message = ""
    @State private var sending = false
    @State private var error: String?

    private static let scores = [301, 501, 701]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        SocialAvatar(author: other, size: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Vyzvat \(other.displayName)")
                                .font(.headline)
                            Text("Online X01 · výsledek počítá server")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                Section {
                    Picker("Start", selection: $rules.startingScore) {
                        ForEach(Self.scores, id: \.self) { Text("\($0)").tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Picker("Zavření", selection: Binding(get: { OutRule(rawValue: rules.outRule) ?? .double }, set: { rules.outRule = $0.rawValue })) {
                        ForEach(OutRule.allCases) { Text($0.title).tag($0) }
                    }
                } header: {
                    Text("Herní režim")
                }
                Section {
                    Picker("Formát", selection: Binding(get: { MatchFormat(rawValue: rules.format) ?? .firstTo }, set: { rules.format = $0.rawValue })) {
                        ForEach(MatchFormat.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Stepper("Legy k výhře: \(rules.legsToWin)", value: $rules.legsToWin, in: 1...11)
                    Stepper(rules.setsToWin > 1 ? "Sety k výhře: \(rules.setsToWin)" : "Bez setů", value: $rules.setsToWin, in: 1...7)
                } header: {
                    Text("Délka")
                } footer: {
                    Text(rules.summary)
                }
                Section("Kdy") {
                    Picker("Kdy", selection: $scheduled) {
                        Text("Hned").tag(false)
                        Text("Naplánovat").tag(true)
                    }
                    .pickerStyle(.segmented)
                    if scheduled {
                        DatePicker("Začátek", selection: $date, in: Date.now.addingTimeInterval(600)...Date.now.addingTimeInterval(14 * 86400))
                    }
                }
                Section("Vzkaz") {
                    TextField("Nepovinný vzkaz", text: $message, axis: .vertical)
                        .lineLimit(1...3)
                }
                Section {
                    Button {
                        send()
                    } label: {
                        HStack {
                            Spacer()
                            if sending {
                                ProgressView().tint(.black)
                            } else {
                                Label("Poslat výzvu", systemImage: "bolt.fill").font(.headline)
                            }
                            Spacer()
                        }
                        .foregroundStyle(.black)
                        .frame(minHeight: 44)
                    }
                    .listRowBackground(Theme.brand)
                    .disabled(sending)
                } header: {
                    if let error {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.red)
                            .textCase(nil)
                    }
                } footer: {
                    Text("Výzva platí 24 hodin. Po přijetí kdokoli z vás spustí soukromou online lobby. Vyzvat jde jen přátele a s každým můžeš mít jednu otevřenou výzvu.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(white: 0.06))
            .navigationTitle("Dart Battle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zavřít", systemImage: "xmark", action: onClose)
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color(white: 0.06))
        .sensoryFeedback(.success, trigger: sending) { old, new in old && !new && error == nil }
    }

    private func send() {
        guard !sending else { return }
        sending = true
        error = nil
        let draft = SocialBattleDraft(rules: rules, scheduledAt: scheduled ? date : nil)
        Task {
            let failure = await onSend(draft, message)
            sending = false
            if let failure { error = failure } else { onClose() }
        }
    }
}

// MARK: - Checkout a statistiky

/// Zadání skóre pro asistenta zavření.
struct SocialChatCheckoutSheet: View {
    var onSend: (Int) -> Void
    var onClose: () -> Void
    @State private var score = 121

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("\(score)")
                    .font(.system(size: 72, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(Theme.brand)
                    .contentTransition(.numericText(value: Double(score)))
                Stepper("Zbývá \(score)", value: $score, in: 2...170)
                    .labelsHidden()
                Slider(value: Binding(get: { Double(score) }, set: { score = Int($0.rounded()) }), in: 2...170, step: 1)
                    .tint(Theme.brand)
                    .accessibilityLabel("Zbývající skóre")
                    .accessibilityValue("\(score)")
                Text("Cestu spočítá Dartiqo podle pevných pravidel (double out). Bez AI, okamžitě.")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
                Button {
                    onSend(score)
                } label: {
                    Label("Poslat checkout", systemImage: "scope")
                        .font(.headline)
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(Theme.brand, in: Capsule())
                }
                .buttonStyle(SocialTileStyle())
            }
            .padding(24)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(Color(white: 0.06))
            .navigationTitle("Checkout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zavřít", systemImage: "xmark", action: onClose)
                }
            }
        }
        .preferredColorScheme(.dark)
        // Střední výška má na iPadu pevných 400 bodů a tlačítko by leželo na okraji.
        .presentationDetents([WideLayout.usesColumns ? .height(444) : .medium])
        .presentationBackground(Color(white: 0.06))
        .sensoryFeedback(.selection, trigger: score)
    }
}

/// Výběr období sdílených statistik.
struct SocialChatStatsSheet: View {
    var onSend: (SocialStatsPeriod) -> Void
    var onClose: () -> Void

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text("Statistiky spočítá server z tvých dohraných X01 zápasů, takže je nejde upravit.")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.6))
                ForEach(SocialStatsPeriod.allCases) { period in
                    Button {
                        onSend(period)
                    } label: {
                        HStack {
                            Image(systemName: "chart.bar.xaxis")
                            Text(period.title).font(.headline)
                            Spacer()
                            Image(systemName: "paperplane.fill")
                        }
                        .foregroundStyle(.white)
                        .padding(16)
                        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(SocialTileStyle())
                }
            }
            .padding(20)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(Color(white: 0.06))
            .navigationTitle("Sdílet statistiky")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zavřít", systemImage: "xmark", action: onClose)
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.medium])
        .presentationBackground(Color(white: 0.06))
    }
}
